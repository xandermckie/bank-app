import { useState, type ReactElement } from 'react';
import { useBank } from '../BankContext';
import { formatMoney } from '../money';
import { dailyDepositLimitCents } from '../store';
import { DemoBanner } from '../components/DemoBanner';
import { PrimaryButton } from '../components/PrimaryButton';

export function DepositScreen(): ReactElement {
  const bank = useBank();
  const accounts = bank.snapshot.accounts.filter((a) => a.kind === 'checking' || a.kind === 'savings');
  const [accountId, setAccountId] = useState(accounts[0]?.id ?? '');
  const [amount, setAmount] = useState('');
  const [endorsed, setEndorsed] = useState(false);
  const [front, setFront] = useState(false);
  const [back, setBack] = useState(false);
  const [error, setError] = useState('');
  const [conf, setConf] = useState('');
  const [rejected, setRejected] = useState('');
  const [history, setHistory] = useState(false);
  const used = bank.store.dailyDepositUsed();

  if (history) {
    return (
      <div className="screen">
        <div className="nav">
          <button className="link" type="button" onClick={() => setHistory(false)}>Back</button>
          <h1>Deposit history</h1>
          <span style={{ width: 44 }} />
        </div>
        <div className="pad">
          {bank.snapshot.deposits.map((d) => (
            <div key={d.id} className="card">
              <div>{d.accountName} · {formatMoney(d.amountCents)}</div>
              <div className="muted">{d.status} · {d.confirmation}</div>
              {d.rejectionReason ? <div className="error">{d.rejectionReason}</div> : null}
            </div>
          ))}
        </div>
      </div>
    );
  }

  if (conf) {
    return (
      <div className="screen pad">
        <h1>{rejected ? 'Deposit rejected' : 'Check submitted'}</h1>
        <p>{rejected || 'Funds availability in this demo: up to $200.00 immediately; remainder next business day. Not a real Reg CC disclosure.'}</p>
        <p className="mono">Confirmation {conf}</p>
        <PrimaryButton title="Done" onClick={() => { setConf(''); setAmount(''); setFront(false); setBack(false); setEndorsed(false); setRejected(''); }} />
      </div>
    );
  }

  return (
    <div className="screen">
      <div className="nav">
        <span style={{ width: 64 }} />
        <h1>Deposit</h1>
        <button className="link" type="button" onClick={() => setHistory(true)}>History</button>
      </div>
      <DemoBanner compact />
      <div className="pad">
        <label className="field">Deposit to
          <select value={accountId} onChange={(e) => setAccountId(e.target.value)}>
            {accounts.map((a) => <option key={a.id} value={a.id}>{a.name} · {a.shareId}</option>)}
          </select>
        </label>
        <label className="field">Amount
          <input inputMode="decimal" value={amount} onChange={(e) => setAmount(e.target.value)} aria-label="Amount in dollars" />
        </label>
        <p className="muted">Endorse the back: your signature and “For mobile deposit only to X Credit Union”.</p>
        <label className="toggle">
          <input type="checkbox" checked={endorsed} onChange={(e) => setEndorsed(e.target.checked)} /> I endorsed the check
        </label>
        <label className="field">Front of check
          <input type="file" accept="image/*" capture="environment" aria-label="Front of check" onChange={() => setFront(true)} />
          {front ? <span className="success">Front captured</span> : null}
        </label>
        <label className="field">Back of check
          <input type="file" accept="image/*" capture="environment" aria-label="Back of check" onChange={() => setBack(true)} />
          {back ? <span className="success">Back captured</span> : null}
        </label>
        <div className="card">
          <strong>Demo limits</strong>
          <p className="muted">Daily limit {formatMoney(dailyDepositLimitCents)}. Used today {formatMoney(used)}.</p>
        </div>
        {error ? <p className="error" role="alert">{error}</p> : null}
        <PrimaryButton title="Submit check" disabled={!endorsed} onClick={() => {
          try {
            const row = bank.store.deposit(accountId, amount, front, back, endorsed);
            setConf(row.confirmation);
            setRejected(row.rejectionReason ?? '');
            bank.refresh();
            setError('');
          } catch (err) {
            setError(err instanceof Error ? err.message : 'Deposit failed');
          }
        }} />
      </div>
    </div>
  );
}
