/** Integer-cent money helpers. Floats round incorrectly on transfers. */
export function parseMoney(raw: string): number | null {
  const trimmed = raw.trim().replace('$', '').replace(/,/g, '');
  if (trimmed === '') return null;
  const value = Number(trimmed);
  if (!Number.isFinite(value)) return null;
  return Math.round(value * 100);
}

export function formatMoney(cents: number): string {
  return new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency: 'USD',
  }).format(cents / 100);
}

export function confirmation(): string {
  return `XCU${crypto.randomUUID().replace(/-/g, '').slice(0, 10).toUpperCase()}`;
}

export function nowStamp(): string {
  return new Date().toISOString().slice(0, 16).replace('T', ' ');
}

export function today(): string {
  return new Date().toISOString().slice(0, 10);
}

export function accountGroup(kind: import('./types').AccountKind): import('./types').AccountGroup {
  if (kind === 'checking') return 'Checking & Shares';
  if (kind === 'savings' || kind === 'cd') return 'Savings & CDs';
  if (kind === 'investment') return 'Investing';
  return 'Loans';
}

export function canSend(kind: import('./types').AccountKind): boolean {
  return kind === 'checking' || kind === 'savings';
}

export function isLoan(kind: import('./types').AccountKind): boolean {
  return kind === 'autoLoan' || kind === 'personalLoan' || kind === 'mortgage';
}

export function allowsDeposit(kind: import('./types').AccountKind): boolean {
  return kind === 'checking' || kind === 'savings';
}
