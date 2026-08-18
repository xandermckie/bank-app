import { useState, type ReactElement } from 'react';
import { useBank } from '../BankContext';
import { formatMoney } from '../money';
import { DemoBanner } from '../components/DemoBanner';
import { PrimaryButton } from '../components/PrimaryButton';

type Rail = 'internal' | 'loan' | 'external' | 'member';

export function TransferScreen(): ReactElement {
  const bank = useBank();
  const senders = bank.snapshot.accounts.filter((a) => a.kind === 'checking' || a.kind === 'savings');
  const [fromId, setFromId] = useState(senders[0]?.id ?? '');
  const [rail, setRail] = useState<Rail>('internal');
  const [toId, setToId] = useState('');
  const [externalId, setExternalId] = useState(bank.snapshot.externals[0]?.id ?? '');
  const [memberNumber, setMemberNumber] = useState('');
  const [amount, setAmount] = useState('');
  const [memo, setMemo] = useState('');
  const [sendNow, setSendNow] = useState(true);
  const [schedule, setSchedule] = useState('');
  const [error, setError] = useState('');
  const [review, setReview] = useState(false);
  const [conf, setConf] = useState('');
  const [activity, setActivity] = useState(false);
  const [manageExt, setManageExt] = useState(false);

  const internals = bank.snapshot.accounts.filter((a) => a.id !== fromId && a.kind !== 'autoLoan' && a.kind !== 'personalLoan' && a.kind !== 'mortgage');
  const loans = bank.snapshot.accounts.filter((a) => a.kind === 'autoLoan' || a.kind === 'personalLoan' || a.kind === 'mortgage');

  if (activity) {
    return (
      <div className="screen">
        <div className="nav">
          <button className="link" type="button" onClick={() => setActivity(false)}>Back</button>
          <h1>Transfer activity</h1>
          <span style={{ width: 44 }} />
        </div>
        <div className="pad">
          {bank.snapshot.transfers.map((t) => (
            <div key={t.id} className="card">
              <div>{t.fromLabel} → {t.toLabel}</div>
              <div className="mono">{formatMoney(t.amountCents)}</div>
              <div className="muted">{t.status} · {t.confirmation}</div>
            </div>
          ))}
        </div>
      </div>
    );
  }

  if (manageExt) {
    return <ExternalForm onBack={() => setManageExt(false)} />;
  }

  if (conf) {
    return (
      <div className="screen pad">
        <h1>Transfer submitted</h1>
        <p>This is a demo. No real funds moved.</p>
        <p className="mono">Confirmation {conf}</p>
        <PrimaryButton title="Done" onClick={() => { setConf(''); setAmount(''); }} />
      </div>
    );
  }

  return (
    <div className="screen">
      <div className="nav">
        <span style={{ width: 64 }} />
        <h1>Transfer</h1>
        <button className="link" type="button" onClick={() => setActivity(true)}>Activity</button>
      </div>
      <DemoBanner compact />
      <div className="pad">
        <label className="field">From
          <select value={fromId} onChange={(e) => setFromId(e.target.value)}>
            {senders.map((a) => <option key={a.id} value={a.id}>{a.name} · {formatMoney(a.availableCents)}</option>)}
          </select>
        </label>
        <label className="field">Destination type
          <select value={rail} onChange={(e) => setRail(e.target.value as Rail)}>
            <option value="internal">X CU account</option>
            <option value="loan">Pay a loan</option>
            <option value="external">External bank (ACH)</option>
            <option value="member">Member-to-member</option>
          </select>
        </label>
        {rail === 'internal' || rail === 'loan' ? (
          <label className="field">To
            <select value={toId} onChange={(e) => setToId(e.target.value)}>
              <option value="">Select</option>
              {(rail === 'loan' ? loans : internals).map((a) => <option key={a.id} value={a.id}>{a.name} · {a.shareId}</option>)}
            </select>
          </label>
        ) : null}
        {rail === 'external' ? (
          <label className="field">External
            <select value={externalId} onChange={(e) => setExternalId(e.target.value)}>
              {bank.snapshot.externals.map((e) => <option key={e.id} value={e.id}>{e.nickname}{e.verified ? '' : ' (unverified)'}</option>)}
            </select>
          </label>
        ) : null}
        {rail === 'external' ? <button className="link" type="button" onClick={() => setManageExt(true)}>Manage external accounts</button> : null}
        {rail === 'member' ? (
          <label className="field">Member number
            <input inputMode="numeric" value={memberNumber} onChange={(e) => setMemberNumber(e.target.value)} />
          </label>
        ) : null}
        <label className="field">Amount
          <input inputMode="decimal" value={amount} onChange={(e) => setAmount(e.target.value)} aria-label="Amount in dollars" />
        </label>
        <label className="field">Memo (optional)
          <input value={memo} onChange={(e) => setMemo(e.target.value)} />
        </label>
        <label className="toggle">
          <input type="checkbox" checked={sendNow} onChange={(e) => setSendNow(e.target.checked)} /> Send now
        </label>
        {!sendNow ? (
          <label className="field">Send on
            <input type="date" value={schedule} onChange={(e) => setSchedule(e.target.value)} />
          </label>
        ) : null}
        {error ? <p className="error" role="alert">{error}</p> : null}
        <PrimaryButton title="Review" onClick={() => { setError(''); setReview(true); }} />
      </div>
      {review ? (
        <div className="card" style={{ position: 'absolute', inset: '20% 16px auto', zIndex: 4 }}>
          <h2>Review</h2>
          <p>From {senders.find((a) => a.id === fromId)?.name}</p>
          <p>Amount {amount}</p>
          <p className="muted">Confirm with simulated Face ID. Demo only — no real ACH.</p>
          <PrimaryButton title="Confirm transfer" onClick={() => {
            try {
              const rec = bank.store.transfer({
                fromId,
                toAccountId: rail === 'internal' || rail === 'loan' ? toId : undefined,
                toExternalId: rail === 'external' ? externalId : undefined,
                toMemberNumber: rail === 'member' ? memberNumber : undefined,
                amountText: amount,
                memo,
                scheduledOn: sendNow ? null : schedule,
              });
              setReview(false);
              setConf(rec.confirmation);
              bank.refresh();
            } catch (err) {
              setReview(false);
              setError(err instanceof Error ? err.message : 'Transfer failed');
            }
          }} />
          <button className="btn ghost" type="button" onClick={() => setReview(false)}>Cancel</button>
        </div>
      ) : null}
    </div>
  );
}

interface ExternalFormProps {
  onBack: () => void;
}

function ExternalForm({ onBack }: ExternalFormProps): ReactElement {
  const bank = useBank();
  const [nickname, setNickname] = useState('');
  const [routing, setRouting] = useState('');
  const [number, setNumber] = useState('');
  const [pendingId, setPendingId] = useState('');
  const [m1, setM1] = useState('');
  const [m2, setM2] = useState('');
  const [msg, setMsg] = useState('');
  const pending = bank.snapshot.externals.find((e) => e.id === pendingId);

  return (
    <div className="screen">
      <div className="nav">
        <button className="link" type="button" onClick={onBack}>Back</button>
        <h1>External accounts</h1>
        <span style={{ width: 44 }} />
      </div>
      <div className="pad">
        {bank.snapshot.externals.map((e) => (
          <div key={e.id} className="card">{e.nickname} · {e.verified ? 'Verified' : 'Needs verification'}</div>
        ))}
        <label className="field">Nickname<input value={nickname} onChange={(e) => setNickname(e.target.value)} /></label>
        <label className="field">Routing number<input inputMode="numeric" value={routing} onChange={(e) => setRouting(e.target.value)} /></label>
        <label className="field">Account number<input value={number} onChange={(e) => setNumber(e.target.value)} /></label>
        <PrimaryButton title="Add and send micro-deposits" onClick={() => {
          try {
            const ext = bank.store.addExternal(nickname, routing, number, 'checking');
            setPendingId(ext.id);
            setMsg(`Demo micro-deposits: ${ext.demoMicroCents?.map((c) => formatMoney(c)).join(' and ')}`);
            bank.refresh();
          } catch (err) {
            setMsg(err instanceof Error ? err.message : 'Failed');
          }
        }} />
        {pending && !pending.verified ? (
          <>
            <p className="muted">{msg}</p>
            <label className="field">First amount<input value={m1} onChange={(e) => setM1(e.target.value)} /></label>
            <label className="field">Second amount<input value={m2} onChange={(e) => setM2(e.target.value)} /></label>
            <PrimaryButton title="Verify" onClick={() => {
              try {
                bank.store.verifyExternal(pending.id, m1, m2);
                setMsg('Account verified.');
                bank.refresh();
              } catch (err) {
                setMsg(err instanceof Error ? err.message : 'Failed');
              }
            }} />
          </>
        ) : <p className="muted">{msg}</p>}
      </div>
    </div>
  );
}
