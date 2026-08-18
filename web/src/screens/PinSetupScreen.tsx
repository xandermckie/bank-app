import { useState, type ReactElement } from 'react';
import { useBank } from '../BankContext';
import { DemoBanner } from '../components/DemoBanner';
import { PrimaryButton } from '../components/PrimaryButton';

export function PinSetupScreen(): ReactElement {
  const bank = useBank();
  const [pin, setPin] = useState('');
  const [confirm, setConfirm] = useState('');

  return (
    <div className="screen pad">
      <DemoBanner />
      <h1>App PIN</h1>
      <p>Create a 6-digit PIN. On the real iOS app this is a salted hash in Keychain. This browser preview keeps it in memory only.</p>
      <label className="field">PIN<input type="password" inputMode="numeric" maxLength={6} value={pin} onChange={(e) => setPin(e.target.value)} /></label>
      <label className="field">Confirm PIN<input type="password" inputMode="numeric" maxLength={6} value={confirm} onChange={(e) => setConfirm(e.target.value)} /></label>
      {bank.error ? <p className="error" role="alert">{bank.error}</p> : null}
      <PrimaryButton title="Save PIN" disabled={pin.length !== 6 || pin !== confirm} onClick={() => bank.savePin(pin)} />
      <button className="btn ghost" type="button" onClick={bank.skipPin}>Skip for now</button>
    </div>
  );
}
