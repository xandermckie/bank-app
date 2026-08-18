import type { ReactElement } from 'react';
import { useBank } from '../BankContext';
import { DemoBanner } from '../components/DemoBanner';
import { PrimaryButton } from '../components/PrimaryButton';

export function BioSetupScreen(): ReactElement {
  const bank = useBank();

  return (
    <div className="screen pad">
      <DemoBanner />
      <h1>Quick unlock</h1>
      <p>Windows cannot run real Face ID. This button simulates a successful biometric unlock for the pitch.</p>
      <PrimaryButton title="Enable simulated Face ID" onClick={() => bank.enableBio(true)} />
      <button className="btn ghost" type="button" onClick={() => bank.enableBio(false)}>Not now</button>
    </div>
  );
}
