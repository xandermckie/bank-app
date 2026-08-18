import type { ReactElement } from 'react';
import { useBank } from '../BankContext';
import { formatMoney } from '../money';
import type { Account } from '../types';

interface AccountDetailScreenProps {
  account: Account;
  onBack: () => void;
}

export function AccountDetailScreen({ account, onBack }: AccountDetailScreenProps): ReactElement {
  const bank = useBank();
  const txs = bank.snapshot.transactions.filter((t) => t.accountId === account.id);
  const money = (cents: number): string => (bank.hideBalances ? '••••••' : formatMoney(cents));

  return (
    <div className="screen">
      <div className="nav">
        <button className="link" type="button" onClick={onBack}>Back</button>
        <h1>{account.name}</h1>
        <span style={{ width: 44 }} />
      </div>
      <div className="pad">
        <div className="mono" style={{ fontSize: 32 }}>{money(account.balanceCents)}</div>
        <p className="muted">Available {money(account.availableCents)}</p>
        <p className="muted">{account.maskedNumber} · {account.shareId}</p>
        <button className="btn" type="button" onClick={() => { bank.setTab('transfer'); onBack(); }}>Move money</button>
        <h2 className="section" style={{ marginTop: 24 }}>Activity</h2>
        {txs.length === 0 ? <p className="muted">No transactions yet.</p> : null}
        {txs.map((tx) => (
          <div key={tx.id} className="card row">
            <div className="grow">
              <div>{tx.name}</div>
              <div className="muted">{tx.postedOn}{tx.pending ? ' · Pending' : ''}</div>
            </div>
            <div className="mono">{formatMoney(tx.amountCents)}</div>
          </div>
        ))}
      </div>
    </div>
  );
}
