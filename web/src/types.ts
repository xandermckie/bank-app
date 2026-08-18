/** Domain types for the browser preview of X Credit Union. */
export type AccountKind =
  | 'checking'
  | 'savings'
  | 'cd'
  | 'autoLoan'
  | 'personalLoan'
  | 'mortgage'
  | 'investment';

export type AccountGroup = 'Checking & Shares' | 'Savings & CDs' | 'Loans' | 'Investing';

export interface Account {
  id: string;
  name: string;
  kind: AccountKind;
  shareId: string;
  maskedNumber: string;
  balanceCents: number;
  availableCents: number;
}

export interface Member {
  fullName: string;
  username: string;
  memberNumber: string;
  phoneMasked: string;
  eligibility: string;
}

export interface Transaction {
  id: string;
  accountId: string;
  postedOn: string;
  amountCents: number;
  name: string;
  pending: boolean;
}

export type RailStatus = 'pending' | 'scheduled' | 'posted' | 'rejected';

export interface TransferRecord {
  id: string;
  fromLabel: string;
  toLabel: string;
  amountCents: number;
  status: RailStatus;
  confirmation: string;
  createdOn: string;
  scheduledOn: string | null;
  memo: string;
}

export interface ExternalAccount {
  id: string;
  nickname: string;
  routingMasked: string;
  accountMasked: string;
  accountType: string;
  verified: boolean;
  demoMicroCents: number[] | null;
}

export interface CheckDeposit {
  id: string;
  accountName: string;
  amountCents: number;
  status: RailStatus;
  confirmation: string;
  createdOn: string;
  rejectionReason: string | null;
}

export interface Payee {
  id: string;
  name: string;
}

export interface BillPayment {
  id: string;
  payeeName: string;
  amountCents: number;
  status: RailStatus;
  confirmation: string;
  sendOn: string;
}

export interface Card {
  id: string;
  name: string;
  lastFour: string;
  frozen: boolean;
}

export interface InboxItem {
  id: string;
  title: string;
  body: string;
  createdOn: string;
  read: boolean;
}

export interface MemberDocument {
  id: string;
  title: string;
  category: string;
  postedOn: string;
}

export interface AppSnapshot {
  member: Member;
  accounts: Account[];
  transactions: Transaction[];
  transfers: TransferRecord[];
  externals: ExternalAccount[];
  deposits: CheckDeposit[];
  payees: Payee[];
  bills: BillPayment[];
  cards: Card[];
  inbox: InboxItem[];
  documents: MemberDocument[];
  hideBalances: boolean;
  overdraftEnabled: boolean;
}
