import type { ReactElement } from 'react';
import type { Tab } from '../BankContext';
import { Camera, LayoutGrid, ArrowUpDown, Wallet } from 'lucide-react';

interface TabBarProps {
  tab: Tab;
  onChange: (tab: Tab) => void;
}

export function TabBar({ tab, onChange }: TabBarProps): ReactElement {
  const items: { id: Tab; label: string; icon: typeof Wallet }[] = [
    { id: 'accounts', label: 'Accounts', icon: Wallet },
    { id: 'transfer', label: 'Transfer', icon: ArrowUpDown },
    { id: 'deposit', label: 'Deposit', icon: Camera },
    { id: 'menu', label: 'Menu', icon: LayoutGrid },
  ];

  return (
    <nav className="tabs" aria-label="Primary">
      {items.map((item) => {
        const Icon = item.icon;
        return (
          <button
            key={item.id}
            type="button"
            className={tab === item.id ? 'active' : ''}
            aria-current={tab === item.id ? 'page' : undefined}
            onClick={() => onChange(item.id)}
          >
            <Icon size={20} aria-hidden />
            {item.label}
          </button>
        );
      })}
    </nav>
  );
}
