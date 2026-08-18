/** In-memory ledger for the Windows web preview. Session-only; not a real core. */
import type {
  Account,
  AppSnapshot,
  BillPayment,
  CheckDeposit,
  ExternalAccount,
  Member,
  Payee,
  TransferRecord,
} from './types';
import {
  allowsDeposit,
  canSend,
  confirmation,
  formatMoney,
  isLoan,
  nowStamp,
  parseMoney,
  today,
} from './money';

const DAILY_DEPOSIT_LIMIT = 500000;

function seed(): AppSnapshot {
  const checking1: Account = {
    id: 'acc-chk-9',
    name: 'Power Checking',
    kind: 'checking',
    shareId: 'S:0009',
    maskedNumber: '••••1415',
    balanceCents: 284762,
    availableCents: 284762,
  };
  const checking2: Account = {
    id: 'acc-chk-11',
    name: 'Everyday Checking',
    kind: 'checking',
    shareId: 'S:0011',
    maskedNumber: '••••1415',
    balanceCents: 120519,
    availableCents: 118019,
  };
  return {
    member: {
      fullName: 'Alex Rivera',
      username: 'arivera',
      memberNumber: '10004218',
      phoneMasked: '•••-••-1234',
      eligibility: 'fire',
    },
    accounts: [
      checking1,
      checking2,
      {
        id: 'acc-sav-3',
        name: 'Vacation',
        kind: 'savings',
        shareId: 'S:0003',
        maskedNumber: '••••1415',
        balanceCents: 85000,
        availableCents: 85000,
      },
      {
        id: 'acc-sav-1',
        name: 'General Share',
        kind: 'savings',
        shareId: 'S:0001',
        maskedNumber: '••••1415',
        balanceCents: 342155,
        availableCents: 342155,
      },
      {
        id: 'acc-cd-20',
        name: '12-Month Certificate',
        kind: 'cd',
        shareId: 'S:0020',
        maskedNumber: '••••1415',
        balanceCents: 500000,
        availableCents: 500000,
      },
      {
        id: 'acc-loan-auto',
        name: 'Auto Loan',
        kind: 'autoLoan',
        shareId: 'L:0104',
        maskedNumber: '••••8821',
        balanceCents: 1824000,
        availableCents: 1824000,
      },
      {
        id: 'acc-loan-sig',
        name: 'Signature Loan',
        kind: 'personalLoan',
        shareId: 'L:0108',
        maskedNumber: '••••3340',
        balanceCents: 410000,
        availableCents: 410000,
      },
      {
        id: 'acc-loan-mtg',
        name: 'Home Loan',
        kind: 'mortgage',
        shareId: 'L:0201',
        maskedNumber: '••••1102',
        balanceCents: 18750000,
        availableCents: 18750000,
      },
      {
        id: 'acc-inv-1',
        name: 'X Invest Brokerage',
        kind: 'investment',
        shareId: 'I:0001',
        maskedNumber: '••••6704',
        balanceCents: 234018,
        availableCents: 234018,
      },
    ],
    transactions: [
      { id: 't1', accountId: checking1.id, postedOn: '2026-08-17', amountCents: -1845, name: 'City Fuel', pending: false },
      { id: 't2', accountId: checking1.id, postedOn: '2026-08-16', amountCents: 210000, name: 'Payroll — KC Fire', pending: false },
      { id: 't3', accountId: checking1.id, postedOn: '2026-08-15', amountCents: -5620, name: 'Grocery Market', pending: false },
      { id: 't4', accountId: checking2.id, postedOn: '2026-08-14', amountCents: -2500, name: 'Pending ACH', pending: true },
    ],
    transfers: [
      {
        id: 'tr1',
        fromLabel: 'Power Checking',
        toLabel: 'Vacation',
        amountCents: 10000,
        status: 'posted',
        confirmation: 'XCUAB12CD34EF',
        createdOn: '2026-08-01 09:12',
        scheduledOn: null,
        memo: 'Beach fund',
      },
    ],
    externals: [
      {
        id: 'ext-1',
        nickname: 'City Bank Checking',
        routingMasked: '••••0021',
        accountMasked: '••••9910',
        accountType: 'checking',
        verified: true,
        demoMicroCents: null,
      },
    ],
    deposits: [
      {
        id: 'dep-1',
        accountName: 'Power Checking',
        amountCents: 15000,
        status: 'posted',
        confirmation: 'XCUDEP111AAA',
        createdOn: '2026-08-08 11:40',
        rejectionReason: null,
      },
    ],
    payees: [
      { id: 'pay-1', name: 'Evergy' },
      { id: 'pay-2', name: 'Water Dept' },
    ],
    bills: [
      { id: 'bill-1', payeeName: 'Evergy', amountCents: 12840, status: 'posted', confirmation: 'XCUBILL01', sendOn: '2026-08-10' },
    ],
    cards: [
      { id: 'card-debit', name: 'Power Checking Debit', lastFour: '1415', frozen: false },
      { id: 'card-credit', name: 'X CU Visa', lastFour: '7742', frozen: false },
    ],
    inbox: [
      { id: 'in-1', title: 'Statement ready', body: 'July 2026 eStatement is in Documents.', createdOn: '2026-08-02 08:00', read: false },
      { id: 'in-2', title: 'Loan payment due', body: 'Auto Loan payment of $425.00 is due Aug 28.', createdOn: '2026-08-18 07:00', read: false },
    ],
    documents: [
      { id: 'doc-1', title: 'July 2026 eStatement', category: 'Statements', postedOn: '2026-08-02' },
      { id: 'doc-2', title: '2025 1099-INT (demo)', category: 'Tax', postedOn: '2026-01-31' },
      { id: 'doc-3', title: 'Privacy notice', category: 'Notices', postedOn: '2026-01-15' },
    ],
    hideBalances: false,
    overdraftEnabled: true,
  };
}

function pushInbox(state: AppSnapshot, title: string, body: string): void {
  state.inbox.unshift({
    id: crypto.randomUUID(),
    title,
    body,
    createdOn: nowStamp(),
    read: false,
  });
}

export const DEMO_USER = 'arivera';
export const DEMO_PASS = 'Demo-2026';

export class WebBankStore {
  state: AppSnapshot = seed();
  mfaCode = '';
  pinHash = '';

  login(username: string, password: string): { masked: string; code: string } {
    if (username.toLowerCase() !== DEMO_USER || password !== DEMO_PASS) {
      throw new Error('Username or password is incorrect.');
    }
    this.mfaCode = String(Math.floor(100000 + Math.random() * 900000));
    return { masked: this.state.member.phoneMasked, code: this.mfaCode };
  }

  verifyMfa(code: string): Member {
    if (code !== this.mfaCode) throw new Error('That code does not match. Try again.');
    pushInbox(this.state, 'New sign-in', 'A sign-in to X Credit Union just completed in this browser demo.');
    return this.state.member;
  }

  setPin(pin: string): void {
    if (!/^\d{6}$/.test(pin)) throw new Error('PIN must be 6 digits.');
    this.pinHash = pin;
  }

  checkPin(pin: string): boolean {
    return this.pinHash !== '' && pin === this.pinHash;
  }

  transfer(input: {
    fromId: string;
    toAccountId?: string;
    toExternalId?: string;
    toMemberNumber?: string;
    amountText: string;
    memo: string;
    scheduledOn: string | null;
  }): TransferRecord {
    const amount = parseMoney(input.amountText);
    if (amount === null || amount <= 0) throw new Error('Enter an amount greater than $0.00.');
    const from = this.state.accounts.find((a) => a.id === input.fromId);
    if (!from || !canSend(from.kind)) throw new Error('Choose a checking or savings account to send from.');
    if (amount > from.availableCents) throw new Error('Available balance is too low for this amount.');

    let toLabel = '';
    const toInternal = input.toAccountId
      ? this.state.accounts.find((a) => a.id === input.toAccountId)
      : undefined;
    if (toInternal) {
      if (toInternal.id === from.id) throw new Error('Choose two different accounts.');
      toLabel = toInternal.name;
    } else if (input.toExternalId) {
      const ext = this.state.externals.find((e) => e.id === input.toExternalId);
      if (!ext) throw new Error('Choose an external account.');
      if (!ext.verified) throw new Error('Verify the external account with micro-deposits first.');
      toLabel = ext.nickname;
    } else if (input.toMemberNumber) {
      const digits = input.toMemberNumber.replace(/\D/g, '');
      if (digits.length !== 8) throw new Error('Member number must be 8 digits.');
      if (digits === this.state.member.memberNumber) throw new Error('You cannot send a member-to-member transfer to your own number.');
      toLabel = `Member ${digits}`;
    } else {
      throw new Error('Choose where the money should go.');
    }

    const scheduled = input.scheduledOn;
    if (!scheduled) {
      from.availableCents -= amount;
      from.balanceCents -= amount;
      if (toInternal) {
        if (isLoan(toInternal.kind)) {
          toInternal.balanceCents = Math.max(0, toInternal.balanceCents - amount);
          toInternal.availableCents = toInternal.balanceCents;
        } else {
          toInternal.availableCents += amount;
          toInternal.balanceCents += amount;
        }
      }
    }

    const record: TransferRecord = {
      id: crypto.randomUUID(),
      fromLabel: from.name,
      toLabel,
      amountCents: amount,
      status: scheduled ? 'scheduled' : 'posted',
      confirmation: confirmation(),
      createdOn: nowStamp(),
      scheduledOn: scheduled,
      memo: input.memo,
    };
    this.state.transfers.unshift(record);
    const title = toInternal && isLoan(toInternal.kind) ? 'Loan payment sent' : 'Transfer sent';
    pushInbox(this.state, title, `${formatMoney(amount)} to ${toLabel}. Conf ${record.confirmation}.`);
    return record;
  }

  addExternal(nickname: string, routing: string, account: string, type: string): ExternalAccount {
    if (routing.replace(/\D/g, '').length !== 9) throw new Error('Routing number must be 9 digits.');
    if (!nickname || !account) throw new Error('Enter a nickname and account number.');
    const ext: ExternalAccount = {
      id: crypto.randomUUID(),
      nickname,
      routingMasked: `••••${routing.slice(-4)}`,
      accountMasked: `••••${account.slice(-4)}`,
      accountType: type,
      verified: false,
      demoMicroCents: [
        Math.floor(12 + Math.random() * 36),
        Math.floor(12 + Math.random() * 36),
      ],
    };
    this.state.externals.push(ext);
    return ext;
  }

  verifyExternal(id: string, a: string, b: string): void {
    const ext = this.state.externals.find((e) => e.id === id);
    if (!ext?.demoMicroCents) throw new Error('External account not found.');
    const c1 = parseMoney(a);
    const c2 = parseMoney(b);
    if (c1 === null || c2 === null) throw new Error('Enter both deposit amounts.');
    const expected = new Set(ext.demoMicroCents);
    if (!expected.has(c1) || !expected.has(c2)) {
      throw new Error('Those amounts do not match the micro-deposits.');
    }
    ext.verified = true;
    ext.demoMicroCents = null;
  }

  deposit(accountId: string, amountText: string, hasFront: boolean, hasBack: boolean, endorsed: boolean): CheckDeposit {
    if (!endorsed) throw new Error('Confirm you endorsed the check.');
    if (!hasFront || !hasBack) throw new Error('Front and back photos are required.');
    const amount = parseMoney(amountText);
    if (amount === null || amount <= 0) throw new Error('Enter the check amount.');
    const account = this.state.accounts.find((a) => a.id === accountId);
    if (!account || !allowsDeposit(account.kind)) throw new Error('Choose a checking or savings account.');
    const used = this.state.deposits
      .filter((d) => d.createdOn.startsWith(today()) && d.status !== 'rejected')
      .reduce((sum, d) => sum + d.amountCents, 0);
    if (amount + used > DAILY_DEPOSIT_LIMIT) {
      throw new Error(`This check would exceed the demo daily deposit limit of ${formatMoney(DAILY_DEPOSIT_LIMIT)}.`);
    }
    const rejected = amount < 100;
    const row: CheckDeposit = {
      id: crypto.randomUUID(),
      accountName: account.name,
      amountCents: amount,
      status: rejected ? 'rejected' : 'pending',
      confirmation: confirmation(),
      createdOn: nowStamp(),
      rejectionReason: rejected ? 'Amount below demo minimum of $1.00.' : null,
    };
    this.state.deposits.unshift(row);
    if (!rejected) {
      const immediate = Math.min(amount, 20000);
      account.availableCents += immediate;
      account.balanceCents += amount;
    }
    pushInbox(
      this.state,
      rejected ? 'Check deposit rejected' : 'Check deposit received',
      `${formatMoney(amount)} to ${account.name}. Conf ${row.confirmation}.`,
    );
    return row;
  }

  dailyDepositUsed(): number {
    return this.state.deposits
      .filter((d) => d.createdOn.startsWith(today()) && d.status !== 'rejected')
      .reduce((sum, d) => sum + d.amountCents, 0);
  }

  payBill(payeeId: string, fromId: string, amountText: string, sendOn: string | null): BillPayment {
    const amount = parseMoney(amountText);
    if (amount === null || amount <= 0) throw new Error('Enter an amount greater than $0.00.');
    const from = this.state.accounts.find((a) => a.id === fromId);
    const payee = this.state.payees.find((p) => p.id === payeeId);
    if (!from || !canSend(from.kind)) throw new Error('Choose a checking or savings account.');
    if (!payee) throw new Error('Choose a payee.');
    if (amount > from.availableCents) throw new Error('Available balance is too low for this amount.');
    if (!sendOn) {
      from.availableCents -= amount;
      from.balanceCents -= amount;
    }
    const bill: BillPayment = {
      id: crypto.randomUUID(),
      payeeName: payee.name,
      amountCents: amount,
      status: sendOn ? 'scheduled' : 'posted',
      confirmation: confirmation(),
      sendOn: sendOn ?? today(),
    };
    this.state.bills.unshift(bill);
    pushInbox(this.state, sendOn ? 'Bill scheduled' : 'Bill paid', `${formatMoney(amount)} to ${payee.name}.`);
    return bill;
  }

  addPayee(name: string): Payee {
    if (!name.trim()) throw new Error('Enter a payee name.');
    const payee = { id: crypto.randomUUID(), name: name.trim() };
    this.state.payees.push(payee);
    return payee;
  }

  freezeCard(id: string, frozen: boolean): void {
    const card = this.state.cards.find((c) => c.id === id);
    if (card) card.frozen = frozen;
  }

  replaceCard(id: string): void {
    const card = this.state.cards.find((c) => c.id === id);
    if (!card) return;
    card.frozen = true;
    pushInbox(this.state, 'Card replacement requested', `A new card ending ${card.lastFour} will mail in this demo as 7–10 days.`);
  }

  travel(destinations: string, start: string, end: string): string {
    if (!destinations.trim()) throw new Error('Enter a destination.');
    const conf = confirmation();
    pushInbox(this.state, 'Travel notice saved', `${destinations} from ${start} to ${end}. Conf ${conf}.`);
    return conf;
  }

  message(subject: string, body: string): string {
    if (!subject.trim() || !body.trim()) throw new Error('Enter a subject and message.');
    const conf = confirmation();
    pushInbox(this.state, 'Message sent', `${subject} — we will reply in this demo inbox. Conf ${conf}.`);
    return conf;
  }

  apply(kind: string, summary: string): string {
    const conf = confirmation();
    pushInbox(this.state, 'Application submitted for review (demo)', `${kind}: ${summary}. Confirmation ${conf}. No underwriting is performed.`);
    return conf;
  }

  markRead(id: string): void {
    const item = this.state.inbox.find((i) => i.id === id);
    if (item) item.read = true;
  }

  reorder(ids: string[]): void {
    this.state.accounts.sort((a, b) => ids.indexOf(a.id) - ids.indexOf(b.id));
  }
}

export const dailyDepositLimitCents = DAILY_DEPOSIT_LIMIT;
