import {
  createContext,
  useCallback,
  useContext,
  useMemo,
  useRef,
  useState,
  type ReactElement,
  type ReactNode,
} from 'react';
import { DEMO_PASS, DEMO_USER, WebBankStore } from './store';
import type { AppSnapshot, Member } from './types';

export type Phase = 'login' | 'mfa' | 'pin' | 'bio' | 'lock' | 'ready';
export type Tab = 'accounts' | 'transfer' | 'deposit' | 'menu';

interface BankContextValue {
  store: WebBankStore;
  snapshot: AppSnapshot;
  phase: Phase;
  tab: Tab;
  setTab: (tab: Tab) => void;
  member: Member | null;
  error: string;
  busy: boolean;
  mfaCode: string;
  mfaMasked: string;
  username: string;
  setUsername: (value: string) => void;
  remember: boolean;
  setRemember: (value: boolean) => void;
  hideBalances: boolean;
  unread: number;
  ping: () => void;
  refresh: () => void;
  signIn: (password: string) => void;
  verifyMfa: (code: string) => void;
  savePin: (pin: string) => void;
  skipPin: () => void;
  enableBio: (on: boolean) => void;
  unlockPin: (pin: string) => void;
  unlockBio: () => void;
  signOut: () => void;
  lock: () => void;
}

const BankContext = createContext<BankContextValue | null>(null);

interface BankProviderProps {
  children: ReactNode;
}

export function BankProvider({ children }: BankProviderProps): ReactElement {
  const storeRef = useRef(new WebBankStore());
  const [, setTick] = useState(0);
  const [phase, setPhase] = useState<Phase>('login');
  const [tab, setTab] = useState<Tab>('accounts');
  const [member, setMember] = useState<Member | null>(null);
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  const [mfaCode, setMfaCode] = useState('');
  const [mfaMasked, setMfaMasked] = useState('');
  const [username, setUsername] = useState(
    () => localStorage.getItem('xcu-user') ?? DEMO_USER,
  );
  const [remember, setRemember] = useState(true);
  const [bioOn, setBioOn] = useState(false);

  const refresh = useCallback((): void => {
    setTick((n) => n + 1);
  }, []);

  const ping = useCallback((): void => {
    /* iOS idle lock uses this; web preview locks when the tab is hidden. */
  }, []);

  const run = useCallback((work: () => void): void => {
    setBusy(true);
    setError('');
    try {
      work();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Something went wrong.');
    } finally {
      setBusy(false);
      ping();
      refresh();
    }
  }, [ping, refresh]);

  const value = useMemo<BankContextValue>(() => {
    const store = storeRef.current;
    return {
      store,
      snapshot: store.state,
      phase,
      tab,
      setTab,
      member,
      error,
      busy,
      mfaCode,
      mfaMasked,
      username,
      setUsername,
      remember,
      setRemember,
      hideBalances: store.state.hideBalances,
      unread: store.state.inbox.filter((i) => !i.read).length,
      ping,
      refresh,
      signIn: (password: string): void => {
        run(() => {
          const result = store.login(username, password);
          setMfaCode(result.code);
          setMfaMasked(result.masked);
          if (remember) localStorage.setItem('xcu-user', username);
          setPhase('mfa');
        });
      },
      verifyMfa: (code: string): void => {
        run(() => {
          setMember(store.verifyMfa(code));
          setPhase(store.pinHash ? (bioOn ? 'ready' : 'bio') : 'pin');
        });
      },
      savePin: (pin: string): void => {
        run(() => {
          store.setPin(pin);
          setPhase('bio');
        });
      },
      skipPin: (): void => setPhase('bio'),
      enableBio: (on: boolean): void => {
        setBioOn(on);
        setPhase('ready');
      },
      unlockPin: (pin: string): void => {
        if (store.checkPin(pin)) {
          setError('');
          setPhase('ready');
        } else {
          setError('That PIN does not match.');
        }
      },
      unlockBio: (): void => {
        if (bioOn) setPhase('ready');
        else setError('Turn on simulated Face ID during setup, or use your PIN.');
      },
      signOut: (): void => {
        setMember(null);
        setPhase('login');
        setTab('accounts');
      },
      lock: (): void => {
        if (phase === 'ready') setPhase('lock');
      },
    };
  }, [phase, tab, member, error, busy, mfaCode, mfaMasked, username, remember, bioOn, ping, refresh, run]);

  return <BankContext.Provider value={value}>{children}</BankContext.Provider>;
}

export function useBank(): BankContextValue {
  const ctx = useContext(BankContext);
  if (!ctx) throw new Error('useBank must be used inside BankProvider');
  return ctx;
}

export { DEMO_PASS, DEMO_USER };
