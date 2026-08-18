import { useState, type ReactElement } from 'react';
import { useBank } from '../BankContext';
import { DemoBanner } from '../components/DemoBanner';
import { PrimaryButton } from '../components/PrimaryButton';

export function MfaScreen(): ReactElement {
  const bank = useBank();
  const [code, setCode] = useState('');

  return (
    <div className="screen pad">
      <DemoBanner />
      <h1>Verify it&apos;s you</h1>
      <p>Enter the 6-digit code we texted to {bank.mfaMasked}.</p>
      <p className="card mono">Demo SMS code: {bank.mfaCode}</p>
      <label className="field">
        One-time code
        <input inputMode="numeric" maxLength={6} value={code} onChange={(e) => setCode(e.target.value.replace(/\D/g, ''))} aria-label="One-time code" />
      </label>
      {bank.error ? <p className="error" role="alert">{bank.error}</p> : null}
      <PrimaryButton title="Verify" busy={bank.busy} disabled={code.length !== 6} onClick={() => bank.verifyMfa(code)} />
      <button className="btn ghost" type="button" onClick={() => bank.signOut()}>Back to sign in</button>
    </div>
  );
}
