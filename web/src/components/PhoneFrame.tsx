import type { ReactElement, ReactNode } from 'react';
import { useBank } from '../BankContext';

interface PhoneFrameProps {
  children: ReactNode;
}

export function PhoneFrame({ children }: PhoneFrameProps): ReactElement {
  const { ping } = useBank();
  const time = new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });

  return (
    <div className="stage">
      <div className="phone" onClick={ping} onKeyDown={ping} role="presentation">
        <div className="status-bar" aria-hidden="true">
          <span>{time}</span>
          <span>X CU</span>
        </div>
        {children}
      </div>
    </div>
  );
}
