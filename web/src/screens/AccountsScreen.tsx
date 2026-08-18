import { useState, type ReactElement } from 'react';
import { Bell, ChevronUp, Eye, EyeOff, SlidersHorizontal } from 'lucide-react';
import { useBank } from '../BankContext';
import { accountGroup, formatMoney } from '../money';
import { DemoBanner } from '../components/DemoBanner';
import type { Account, AccountGroup } from '../types';
import { AccountDetailScreen } from './AccountDetailScreen';
import { InboxScreen } from './InboxScreen';

const GROUPS: AccountGroup[] = ['Checking & Shares', 'Savings & CDs', 'Loans', 'Investing'];

export function AccountsScreen(): ReactElement {
  const bank = useBank();
  const [open, setOpen] = useState<Record<string, boolean>>({
    'Checking & Shares': true,
    'Savings & CDs': true,
    Loans: true,
    Investing: true,
  });
  const [detail, setDetail] = useState<Account | null>(null);
  const [inbox, setInbox] = useState(false);

  if (inbox) return <InboxScreen onClose={() => setInbox(false)} />;
  if (detail) return <AccountDetailScreen account={detail} onBack={() => setDetail(null)} />;

  const deposits = bank.snapshot.accounts.filter((a) => a.kind !== 'investment' && !a.kind.includes('Loan') && a.kind !== 'autoLoan' && a.kind !== 'personalLoan' && a.kind !== 'mortgage');
  const depositTotal = deposits.reduce((s, a) => s + a.availableCents, 0);
  const money = (cents: number): string => (bank.hideBalances ? '••••••' : formatMoney(cents));

  return (
    <div className="screen">
      <div className="nav">
        <button className="icon-btn" type="button" aria-label={`Inbox, ${bank.unread} unread`} onClick={() => setInbox(true)}>
          <Bell size={20} />
        </button>
        <h1>Accounts</h1>
        <button className="icon-btn" type="button" aria-label="Organize accounts" onClick={() => window.alert('Drag reorder is on the iOS app. This preview keeps the seeded order.')}>
          <SlidersHorizontal size={20} />
        </button>
      </div>
      <DemoBanner compact />
      <div className="pad">
        <div className="card row">
          <div className="grow">
            <strong>All deposit accounts</strong>
            <div className="mono" style={{ fontSize: 28 }}>{money(depositTotal)}</div>
            <div className="muted">Available</div>
          </div>
          <div className="badge" aria-label={`${bank.snapshot.accounts.length} accounts`}>{bank.snapshot.accounts.length}</div>
        </div>
        <button
          className="link"
          type="button"
          aria-pressed={bank.hideBalances}
          onClick={() => {
            bank.store.state.hideBalances = !bank.store.state.hideBalances;
            bank.refresh();
          }}
        >
          {bank.hideBalances ? <Eye size={16} /> : <EyeOff size={16} />} {bank.hideBalances ? 'Show balances' : 'Hide balances'}
        </button>
        {GROUPS.map((group) => {
          const items = bank.snapshot.accounts.filter((a) => accountGroup(a.kind) === group);
          if (items.length === 0) return null;
          const total = items.reduce((s, a) => s + a.balanceCents, 0);
          const expanded = open[group];
          return (
            <section key={group}>
              <button
                className="row"
                type="button"
                style={{ width: '100%', border: 0, background: 'none', minHeight: 44 }}
                aria-expanded={expanded}
                onClick={() => setOpen({ ...open, [group]: !expanded })}
              >
                <span className="section grow">{group}</span>
                <span className="mono muted">{money(total)}</span>
                <ChevronUp size={16} style={{ transform: expanded ? undefined : 'rotate(180deg)' }} />
              </button>
              {expanded
                ? items.map((account) => (
                    <button key={account.id} className="card" type="button" style={{ width: '100%', textAlign: 'left', border: 0 }} onClick={() => setDetail(account)}>
                      <div className="row">
                        <div className="grow">
                          <strong>{account.name}</strong>
                          <div className="muted">{account.maskedNumber} · {account.shareId}</div>
                        </div>
                        <div className="mono">{money(account.balanceCents)}</div>
                      </div>
                    </button>
                  ))
                : null}
            </section>
          );
        })}
      </div>
    </div>
  );
}
