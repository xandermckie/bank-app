import { useEffect, type ReactElement } from 'react';
import { BankProvider, useBank } from './BankContext';
import { PhoneFrame } from './components/PhoneFrame';
import { TabBar } from './components/TabBar';
import { LoginScreen } from './screens/LoginScreen';
import { MfaScreen } from './screens/MfaScreen';
import { PinSetupScreen } from './screens/PinSetupScreen';
import { BioSetupScreen } from './screens/BioSetupScreen';
import { LockScreen } from './screens/LockScreen';
import { AccountsScreen } from './screens/AccountsScreen';
import { TransferScreen } from './screens/TransferScreen';
import { DepositScreen } from './screens/DepositScreen';
import { MenuScreen } from './screens/MenuScreen';

function Shell(): ReactElement {
  const bank = useBank();

  useEffect(() => {
    const onHide = (): void => {
      if (document.hidden) bank.lock();
    };
    document.addEventListener('visibilitychange', onHide);
    return () => document.removeEventListener('visibilitychange', onHide);
  }, [bank]);

  let body: ReactElement;
  if (bank.phase === 'login') body = <LoginScreen />;
  else if (bank.phase === 'mfa') body = <MfaScreen />;
  else if (bank.phase === 'pin') body = <PinSetupScreen />;
  else if (bank.phase === 'bio') body = <BioSetupScreen />;
  else if (bank.phase === 'lock') body = <LockScreen />;
  else {
    body = (
      <>
        {bank.tab === 'accounts' ? <AccountsScreen /> : null}
        {bank.tab === 'transfer' ? <TransferScreen /> : null}
        {bank.tab === 'deposit' ? <DepositScreen /> : null}
        {bank.tab === 'menu' ? <MenuScreen /> : null}
        <TabBar tab={bank.tab} onChange={bank.setTab} />
      </>
    );
  }

  return <PhoneFrame>{body}</PhoneFrame>;
}

export default function App(): ReactElement {
  return (
    <BankProvider>
      <Shell />
    </BankProvider>
  );
}
