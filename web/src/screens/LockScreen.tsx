import { useState, type ReactElement } from 'react';
import { useBank } from '../BankContext';
import { DemoBanner } from '../components/DemoBanner';
import { PrimaryButton } from '../components/PrimaryButton';

export function LockScreen(): ReactElement {
  const bank = useBank();
  const [pin, setPin] = useState('');

  return (
    <div className="screen pad">
      <div className="mark" aria-hidden style={{ borderColor: 'var(--navy-fill)', color: 'var(--navy-fill)' }}>X</div>
      <h1 className="center">Session locked</h1>
      <DemoBanner />
      <PrimaryButton title="Unlock with simulated Face ID" onClick={bank.unlockBio} />
      <label className="field">PIN<input type="password" inputMode="numeric" maxLength={6} value={pin} onChange={(e) => setPin(e.target.value)} /></label>
      {bank.error ? <p className="error" role="alert">{bank.error}</p> : null}
      <PrimaryButton title="Unlock with PIN" disabled={pin.length !== 6} onClick={() => bank.unlockPin(pin)} />
      <button className="btn ghost" type="button" onClick={bank.signOut}>Sign off</button>
    </div>
  );
}
