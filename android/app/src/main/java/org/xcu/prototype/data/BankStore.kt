package org.xcu.prototype.data

import java.util.UUID
import kotlin.random.Random

const val DEMO_USER: String = "arivera"
const val DEMO_PASS: String = "Demo-2026"

/** In-memory ledger for the Android demo. Session-only; not a real core. */
class BankStore {
    var state: AppSnapshot = seed()
        private set
    var mfaCode: String = ""
        private set

    fun login(username: String, password: String): Pair<String, String> {
        if (username.lowercase() != DEMO_USER || password != DEMO_PASS) {
            throw IllegalArgumentException("Username or password is incorrect.")
        }
        mfaCode = (100_000 + Random.nextInt(900_000)).toString()
        return state.member.phoneMasked to mfaCode
    }

    fun verifyMfa(code: String): Member {
        if (code != mfaCode) throw IllegalArgumentException("That code does not match. Try again.")
        pushInbox("New sign-in", "A sign-in to X Credit Union just completed in this Android demo.")
        return state.member
    }

    fun transfer(
        fromId: String,
        toAccountId: String?,
        toExternalId: String?,
        toMemberNumber: String?,
        amountText: String,
        memo: String,
        scheduledOn: String?,
    ): TransferRecord {
        val amount = Money.parse(amountText)
        val from = state.accounts.find { it.id == fromId }
        val toInternal = toAccountId?.let { id -> state.accounts.find { it.id == id } }
        val toExternal = toExternalId?.let { id -> state.externals.find { it.id == id } }
        val error = TransferValidator.validate(
            TransferRequest(
                from = from,
                toInternal = toInternal,
                toExternal = toExternal,
                toMemberNumber = toMemberNumber.orEmpty(),
                ownMemberNumber = state.member.memberNumber,
                amount = amount,
            ),
        )
        if (error != null) throw IllegalArgumentException(error.message)
        val cents = amount?.cents ?: throw IllegalArgumentException(TransferValidationError.AmountNotPositive.message)
        checkNotNull(from)

        val toLabel = when {
            toInternal != null -> toInternal.name
            toExternal != null -> toExternal.nickname
            !toMemberNumber.isNullOrBlank() -> "Member ${toMemberNumber.filter { it.isDigit() }}"
            else -> throw IllegalArgumentException(TransferValidationError.MissingDestination.message)
        }

        if (scheduledOn.isNullOrBlank()) {
            from.availableCents -= cents
            from.balanceCents -= cents
            toInternal?.let { dest ->
                if (dest.kind.isLoan()) {
                    dest.balanceCents = (dest.balanceCents - cents).coerceAtLeast(0)
                    dest.availableCents = dest.balanceCents
                } else {
                    dest.availableCents += cents
                    dest.balanceCents += cents
                }
            }
        }

        val record = TransferRecord(
            id = UUID.randomUUID().toString(),
            fromLabel = from.name,
            toLabel = toLabel,
            amountCents = cents,
            status = if (scheduledOn.isNullOrBlank()) RailStatus.Posted else RailStatus.Scheduled,
            confirmation = confirmation(),
            createdOn = nowStamp(),
            scheduledOn = scheduledOn,
            memo = memo,
        )
        state.transfers.add(0, record)
        val title = if (toInternal != null && toInternal.kind.isLoan()) "Loan payment sent" else "Transfer sent"
        pushInbox(title, "${formatMoney(cents)} to $toLabel. Conf ${record.confirmation}.")
        return record
    }

    fun addExternal(nickname: String, routing: String, account: String, type: String): ExternalAccount {
        if (routing.filter { it.isDigit() }.length != 9) {
            throw IllegalArgumentException("Routing number must be 9 digits.")
        }
        if (nickname.isBlank() || account.isBlank()) {
            throw IllegalArgumentException("Enter a nickname and account number.")
        }
        val ext = ExternalAccount(
            id = UUID.randomUUID().toString(),
            nickname = nickname,
            routingMasked = "••••${routing.takeLast(4)}",
            accountMasked = "••••${account.takeLast(4)}",
            accountType = type,
            verified = false,
            demoMicroCents = listOf(12 + Random.nextInt(36), 12 + Random.nextInt(36)),
        )
        state.externals.add(ext)
        return ext
    }

    fun verifyExternal(id: String, a: String, b: String) {
        val ext = state.externals.find { it.id == id }
            ?: throw IllegalArgumentException("External account not found.")
        val micros = ext.demoMicroCents ?: throw IllegalArgumentException("External account not found.")
        val c1 = Money.parse(a)?.cents ?: throw IllegalArgumentException("Enter both deposit amounts.")
        val c2 = Money.parse(b)?.cents ?: throw IllegalArgumentException("Enter both deposit amounts.")
        if (c1 !in micros || c2 !in micros) {
            throw IllegalArgumentException("Those amounts do not match the micro-deposits.")
        }
        ext.verified = true
        ext.demoMicroCents = null
    }

    fun deposit(
        accountId: String,
        amountText: String,
        hasFront: Boolean,
        hasBack: Boolean,
        endorsed: Boolean,
    ): CheckDeposit {
        if (!endorsed) throw IllegalArgumentException("Confirm you endorsed the check.")
        if (!hasFront || !hasBack) throw IllegalArgumentException("Front and back photos are required.")
        val amount = Money.parse(amountText)
        val account = state.accounts.find { it.id == accountId }
        if (account == null || !account.kind.allowsDeposit()) {
            throw IllegalArgumentException("Choose a checking or savings account.")
        }
        TransferValidator.validateDeposit(amount, dailyDepositUsed(), DAILY_DEPOSIT_LIMIT_CENTS)?.let {
            throw IllegalArgumentException(it)
        }
        val cents = amount?.cents ?: throw IllegalArgumentException("Enter the check amount.")
        val rejected = cents < 100
        val row = CheckDeposit(
            id = UUID.randomUUID().toString(),
            accountName = account.name,
            amountCents = cents,
            status = if (rejected) RailStatus.Rejected else RailStatus.Pending,
            confirmation = confirmation(),
            createdOn = nowStamp(),
            rejectionReason = if (rejected) "Amount below demo minimum of \$1.00." else null,
        )
        state.deposits.add(0, row)
        if (!rejected) {
            val immediate = minOf(cents, 20_000)
            account.availableCents += immediate
            account.balanceCents += cents
        }
        pushInbox(
            if (rejected) "Check deposit rejected" else "Check deposit received",
            "${formatMoney(cents)} to ${account.name}. Conf ${row.confirmation}.",
        )
        return row
    }

    fun dailyDepositUsed(): Int =
        state.deposits
            .filter { it.createdOn.startsWith(today()) && it.status != RailStatus.Rejected }
            .sumOf { it.amountCents }

    fun payBill(payeeId: String, fromId: String, amountText: String, sendOn: String?): BillPayment {
        val amount = Money.parse(amountText)
        if (amount == null || !amount.isPositive) {
            throw IllegalArgumentException("Enter an amount greater than \$0.00.")
        }
        val from = state.accounts.find { it.id == fromId }
        val payee = state.payees.find { it.id == payeeId }
        if (from == null || !from.kind.canSend()) {
            throw IllegalArgumentException("Choose a checking or savings account.")
        }
        if (payee == null) throw IllegalArgumentException("Choose a payee.")
        if (amount.cents > from.availableCents) {
            throw IllegalArgumentException("Available balance is too low for this amount.")
        }
        if (sendOn.isNullOrBlank()) {
            from.availableCents -= amount.cents
            from.balanceCents -= amount.cents
        }
        val bill = BillPayment(
            id = UUID.randomUUID().toString(),
            payeeName = payee.name,
            amountCents = amount.cents,
            status = if (sendOn.isNullOrBlank()) RailStatus.Posted else RailStatus.Scheduled,
            confirmation = confirmation(),
            sendOn = sendOn ?: today(),
        )
        state.bills.add(0, bill)
        pushInbox(
            if (sendOn.isNullOrBlank()) "Bill paid" else "Bill scheduled",
            "${formatMoney(amount.cents)} to ${payee.name}.",
        )
        return bill
    }

    fun addPayee(name: String): Payee {
        if (name.isBlank()) throw IllegalArgumentException("Enter a payee name.")
        val payee = Payee(UUID.randomUUID().toString(), name.trim())
        state.payees.add(payee)
        return payee
    }

    fun freezeCard(id: String, frozen: Boolean) {
        state.cards.find { it.id == id }?.frozen = frozen
    }

    fun replaceCard(id: String) {
        val card = state.cards.find { it.id == id } ?: return
        card.frozen = true
        pushInbox(
            "Card replacement requested",
            "A new card ending ${card.lastFour} will mail in this demo as 7–10 days.",
        )
    }

    fun travel(destinations: String, start: String, end: String): String {
        if (destinations.isBlank()) throw IllegalArgumentException("Enter a destination.")
        val conf = confirmation()
        pushInbox("Travel notice saved", "$destinations from $start to $end. Conf $conf.")
        return conf
    }

    fun message(subject: String, body: String): String {
        if (subject.isBlank() || body.isBlank()) {
            throw IllegalArgumentException("Enter a subject and message.")
        }
        val conf = confirmation()
        pushInbox("Message sent", "$subject — we will reply in this demo inbox. Conf $conf.")
        return conf
    }

    fun apply(kind: String, summary: String): String {
        val conf = confirmation()
        pushInbox(
            "Application submitted for review (demo)",
            "$kind: $summary. Confirmation $conf. No underwriting is performed.",
        )
        return conf
    }

    fun markRead(id: String) {
        state.inbox.find { it.id == id }?.read = true
    }

    fun toggleHideBalances() {
        state.hideBalances = !state.hideBalances
    }

    fun setOverdraftEnabled(enabled: Boolean) {
        state.overdraftEnabled = enabled
    }

    private fun pushInbox(title: String, body: String) {
        state.inbox.add(
            0,
            InboxItem(
                id = UUID.randomUUID().toString(),
                title = title,
                body = body,
                createdOn = nowStamp(),
                read = false,
            ),
        )
    }
}

private fun seed(): AppSnapshot {
    val checking1 = Account(
        id = "acc-chk-9",
        name = "Power Checking",
        kind = AccountKind.Checking,
        shareId = "S:0009",
        maskedNumber = "••••1415",
        balanceCents = 284_762,
        availableCents = 284_762,
    )
    val checking2 = Account(
        id = "acc-chk-11",
        name = "Everyday Checking",
        kind = AccountKind.Checking,
        shareId = "S:0011",
        maskedNumber = "••••1415",
        balanceCents = 120_519,
        availableCents = 118_019,
    )
    return AppSnapshot(
        member = Member(
            fullName = "Alex Rivera",
            username = DEMO_USER,
            memberNumber = "10004218",
            phoneMasked = "•••-••-1234",
            eligibility = "fire",
        ),
        accounts = mutableListOf(
            checking1,
            checking2,
            Account("acc-sav-3", "Vacation", AccountKind.Savings, "S:0003", "••••1415", 85_000, 85_000),
            Account("acc-sav-1", "General Share", AccountKind.Savings, "S:0001", "••••1415", 342_155, 342_155),
            Account("acc-cd-20", "12-Month Certificate", AccountKind.Cd, "S:0020", "••••1415", 500_000, 500_000),
            Account("acc-loan-auto", "Auto Loan", AccountKind.AutoLoan, "L:0104", "••••8821", 1_824_000, 1_824_000),
            Account("acc-loan-sig", "Signature Loan", AccountKind.PersonalLoan, "L:0108", "••••3340", 410_000, 410_000),
            Account("acc-loan-mtg", "Home Loan", AccountKind.Mortgage, "L:0201", "••••1102", 18_750_000, 18_750_000),
            Account("acc-inv-1", "X Invest Brokerage", AccountKind.Investment, "I:0001", "••••6704", 234_018, 234_018),
        ),
        transactions = mutableListOf(
            LedgerTransaction("t1", checking1.id, "2026-08-17", -1_845, "City Fuel", false),
            LedgerTransaction("t2", checking1.id, "2026-08-16", 210_000, "Payroll — KC Fire", false),
            LedgerTransaction("t3", checking1.id, "2026-08-15", -5_620, "Grocery Market", false),
            LedgerTransaction("t4", checking2.id, "2026-08-14", -2_500, "Pending ACH", true),
        ),
        transfers = mutableListOf(
            TransferRecord(
                id = "tr1",
                fromLabel = "Power Checking",
                toLabel = "Vacation",
                amountCents = 10_000,
                status = RailStatus.Posted,
                confirmation = "XCUAB12CD34EF",
                createdOn = "2026-08-01 09:12",
                scheduledOn = null,
                memo = "Beach fund",
            ),
        ),
        externals = mutableListOf(
            ExternalAccount(
                id = "ext-1",
                nickname = "City Bank Checking",
                routingMasked = "••••0021",
                accountMasked = "••••9910",
                accountType = "checking",
                verified = true,
                demoMicroCents = null,
            ),
        ),
        deposits = mutableListOf(
            CheckDeposit(
                id = "dep-1",
                accountName = "Power Checking",
                amountCents = 15_000,
                status = RailStatus.Posted,
                confirmation = "XCUDEP111AAA",
                createdOn = "2026-08-08 11:40",
                rejectionReason = null,
            ),
        ),
        payees = mutableListOf(Payee("pay-1", "Evergy"), Payee("pay-2", "Water Dept")),
        bills = mutableListOf(
            BillPayment("bill-1", "Evergy", 12_840, RailStatus.Posted, "XCUBILL01", "2026-08-10"),
        ),
        cards = mutableListOf(
            BankCard("card-debit", "Power Checking Debit", "1415", false),
            BankCard("card-credit", "X CU Visa", "7742", false),
        ),
        inbox = mutableListOf(
            InboxItem("in-1", "Statement ready", "July 2026 eStatement is in Documents.", "2026-08-02 08:00", false),
            InboxItem("in-2", "Loan payment due", "Auto Loan payment of $425.00 is due Aug 28.", "2026-08-18 07:00", false),
        ),
        documents = mutableListOf(
            MemberDocument("doc-1", "July 2026 eStatement", "Statements", "2026-08-02"),
            MemberDocument("doc-2", "2025 1099-INT (demo)", "Tax", "2026-01-31"),
            MemberDocument("doc-3", "Privacy notice", "Notices", "2026-01-15"),
        ),
        hideBalances = false,
        overdraftEnabled = true,
    )
}
