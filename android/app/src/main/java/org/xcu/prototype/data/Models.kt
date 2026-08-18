package org.xcu.prototype.data

/** Domain types for the Android prototype. Integer cents only. */
enum class AccountKind {
    Checking,
    Savings,
    Cd,
    AutoLoan,
    PersonalLoan,
    Mortgage,
    Investment,
}

enum class AccountGroup(val title: String) {
    CheckingShares("Checking & Shares"),
    SavingsCds("Savings & CDs"),
    Loans("Loans"),
    Investing("Investing"),
}

data class Account(
    val id: String,
    val name: String,
    val kind: AccountKind,
    val shareId: String,
    val maskedNumber: String,
    var balanceCents: Int,
    var availableCents: Int,
)

data class Member(
    val fullName: String,
    val username: String,
    val memberNumber: String,
    val phoneMasked: String,
    val eligibility: String,
)

data class LedgerTransaction(
    val id: String,
    val accountId: String,
    val postedOn: String,
    val amountCents: Int,
    val name: String,
    val pending: Boolean,
)

enum class RailStatus { Pending, Scheduled, Posted, Rejected }

data class TransferRecord(
    val id: String,
    val fromLabel: String,
    val toLabel: String,
    val amountCents: Int,
    val status: RailStatus,
    val confirmation: String,
    val createdOn: String,
    val scheduledOn: String?,
    val memo: String,
)

data class ExternalAccount(
    val id: String,
    val nickname: String,
    val routingMasked: String,
    val accountMasked: String,
    val accountType: String,
    var verified: Boolean,
    var demoMicroCents: List<Int>?,
)

data class CheckDeposit(
    val id: String,
    val accountName: String,
    val amountCents: Int,
    val status: RailStatus,
    val confirmation: String,
    val createdOn: String,
    val rejectionReason: String?,
)

data class Payee(
    val id: String,
    val name: String,
)

data class BillPayment(
    val id: String,
    val payeeName: String,
    val amountCents: Int,
    val status: RailStatus,
    val confirmation: String,
    val sendOn: String,
)

data class BankCard(
    val id: String,
    val name: String,
    val lastFour: String,
    var frozen: Boolean,
)

data class InboxItem(
    val id: String,
    val title: String,
    val body: String,
    val createdOn: String,
    var read: Boolean,
)

data class MemberDocument(
    val id: String,
    val title: String,
    val category: String,
    val postedOn: String,
)

data class AppSnapshot(
    val member: Member,
    val accounts: MutableList<Account>,
    val transactions: MutableList<LedgerTransaction>,
    val transfers: MutableList<TransferRecord>,
    val externals: MutableList<ExternalAccount>,
    val deposits: MutableList<CheckDeposit>,
    val payees: MutableList<Payee>,
    val bills: MutableList<BillPayment>,
    val cards: MutableList<BankCard>,
    val inbox: MutableList<InboxItem>,
    val documents: MutableList<MemberDocument>,
    var hideBalances: Boolean,
    var overdraftEnabled: Boolean,
)

fun AccountKind.group(): AccountGroup = when (this) {
    AccountKind.Checking -> AccountGroup.CheckingShares
    AccountKind.Savings, AccountKind.Cd -> AccountGroup.SavingsCds
    AccountKind.Investment -> AccountGroup.Investing
    AccountKind.AutoLoan, AccountKind.PersonalLoan, AccountKind.Mortgage -> AccountGroup.Loans
}

fun AccountKind.canSend(): Boolean = this == AccountKind.Checking || this == AccountKind.Savings

fun AccountKind.isLoan(): Boolean =
    this == AccountKind.AutoLoan || this == AccountKind.PersonalLoan || this == AccountKind.Mortgage

fun AccountKind.allowsDeposit(): Boolean = this == AccountKind.Checking || this == AccountKind.Savings
