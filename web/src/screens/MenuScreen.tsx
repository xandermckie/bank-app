import { useState, type ReactElement } from 'react';
import {
  Bell,
  Building2,
  Calendar,
  ChevronUp,
  CreditCard,
  FileText,
  Lock,
  Phone,
  Plane,
  PlusCircle,
  Settings,
  Wallet,
  LineChart,
  ArrowUpDown,
  MapPin,
  AlertTriangle,
} from 'lucide-react';
import { useBank } from '../BankContext';
import { formatMoney } from '../money';
import { DemoBanner } from '../components/DemoBanner';
import { PrimaryButton } from '../components/PrimaryButton';

type MenuKey =
  | 'home'
  | 'profile'
  | 'share'
  | 'loan'
  | 'invest'
  | 'bills'
  | 'cards'
  | 'travel'
  | 'docs'
  | 'contact'
  | 'atm'
  | 'overdraft'
  | 'security'
  | 'alerts'
  | 'scheduled';

export function MenuScreen(): ReactElement {
  const bank = useBank();
  const [page, setPage] = useState<MenuKey>('home');
  const [open, setOpen] = useState<Record<string, boolean>>({
    ACCOUNTS: true,
    INVESTMENTS: true,
    'TRANSFERS & PAYMENTS': true,
    'BILL PAY': true,
    CARDS: true,
    DOCUMENTS: true,
    SERVICES: true,
    SECURITY: true,
  });

  if (page !== 'home') {
    return <MenuFlow page={page} onBack={() => setPage('home')} />;
  }

  const name = bank.member?.username ?? '';
  const masked = name.length > 3 ? '*'.repeat(name.length - 3) + name.slice(-3) : '*****';

  const groups: { title: string; items: { label: string; key: MenuKey; Icon: typeof Wallet }[] }[] = [
    { title: 'ACCOUNTS', items: [
      { label: 'Accounts Overview', key: 'profile', Icon: Wallet },
      { label: 'Open New Share', key: 'share', Icon: PlusCircle },
    ]},
    { title: 'INVESTMENTS', items: [{ label: 'X Invest', key: 'invest', Icon: LineChart }] },
    { title: 'TRANSFERS & PAYMENTS', items: [
      { label: 'Make a Transfer', key: 'home', Icon: ArrowUpDown },
      { label: 'Scheduled Transfers', key: 'scheduled', Icon: Calendar },
      { label: 'Pay a Loan / Apply', key: 'loan', Icon: FileText },
    ]},
    { title: 'BILL PAY', items: [{ label: 'Bill Pay', key: 'bills', Icon: Building2 }] },
    { title: 'CARDS', items: [
      { label: 'Card controls', key: 'cards', Icon: CreditCard },
      { label: 'Travel notifications', key: 'travel', Icon: Plane },
    ]},
    { title: 'DOCUMENTS', items: [{ label: 'eDocuments', key: 'docs', Icon: FileText }] },
    { title: 'SERVICES', items: [
      { label: 'Contact X Credit Union', key: 'contact', Icon: Phone },
      { label: 'ATM & branches', key: 'atm', Icon: MapPin },
      { label: 'Overdraft', key: 'overdraft', Icon: AlertTriangle },
    ]},
    { title: 'SECURITY', items: [
      { label: 'Security settings', key: 'security', Icon: Lock },
      { label: 'Alert preferences', key: 'alerts', Icon: Bell },
    ]},
  ];

  return (
    <div className="screen">
      <div className="nav">
        <button className="icon-btn" type="button" aria-label="Settings" onClick={() => setPage('security')}>
          <Settings size={20} />
        </button>
        <h1>Menu</h1>
        <span style={{ width: 44 }} />
      </div>
      <DemoBanner compact />
      <div className="row pad">
        <div className="grow">
          <strong>{masked}</strong>
          <div className="muted">{bank.member?.fullName}</div>
        </div>
        <button className="link" type="button" onClick={() => {
          if (window.confirm('Sign off? You will need Face ID, PIN, or your password to return.')) bank.signOut();
        }}>Sign off</button>
      </div>
      {groups.map((g) => (
        <section key={g.title}>
          <button
            className="row"
            type="button"
            style={{ width: '100%', border: 0, background: 'none', padding: '0 16px', minHeight: 44 }}
            aria-expanded={open[g.title]}
            onClick={() => setOpen({ ...open, [g.title]: !open[g.title] })}
          >
            <span className="section grow">{g.title}</span>
            <ChevronUp size={16} style={{ transform: open[g.title] ? undefined : 'rotate(180deg)' }} />
          </button>
          {open[g.title]
            ? g.items.map((item) => (
                <button
                  key={item.label}
                  className="menu-item"
                  type="button"
                  onClick={() => {
                    if (item.label === 'Make a Transfer') bank.setTab('transfer');
                    else setPage(item.key);
                  }}
                >
                  <item.Icon size={20} aria-hidden />
                  {item.label}
                </button>
              ))
            : null}
        </section>
      ))}
    </div>
  );
}

interface MenuFlowProps {
  page: Exclude<MenuKey, 'home'>;
  onBack: () => void;
}

function MenuFlow({ page, onBack }: MenuFlowProps): ReactElement {
  const bank = useBank();
  const [msg, setMsg] = useState('');
  const [amount, setAmount] = useState('200');
  const [text, setText] = useState('');
  const [attest, setAttest] = useState(false);

  return (
    <div className="screen">
      <div className="nav">
        <button className="link" type="button" onClick={onBack}>Back</button>
        <h1>{page}</h1>
        <span style={{ width: 44 }} />
      </div>
      <div className="pad">
        {page === 'profile' ? (
          <>
            <p>Name: {bank.member?.fullName}</p>
            <p>Member number: {bank.member?.memberNumber}</p>
            <p>Mobile: {bank.member?.phoneMasked}</p>
            <p>Eligibility: {bank.member?.eligibility}</p>
          </>
        ) : null}
        {page === 'share' || page === 'loan' || page === 'invest' ? (
          <>
            <p className="muted">Submitted for review (demo). No underwriting. {page === 'invest' ? 'Investments are not NCUA insured and can lose principal.' : ''}</p>
            {page === 'invest' ? <p>Suggested demo mix: 60% US stock ETF, 30% bond ETF, 10% cash. $200 minimum.</p> : null}
            <label className="field">Amount or notes<input value={amount} onChange={(e) => setAmount(e.target.value)} /></label>
            <label className="toggle"><input type="checkbox" checked={attest} onChange={(e) => setAttest(e.target.checked)} /> I understand this is a demo</label>
            <PrimaryButton title="Submit for review (demo)" disabled={!attest} onClick={() => setMsg(bank.store.apply(page, amount))} />
          </>
        ) : null}
        {page === 'bills' ? <BillBlock /> : null}
        {page === 'cards' ? (
          bank.snapshot.cards.map((c) => (
            <div key={c.id} className="card">
              <strong>{c.name}</strong>
              <div className="muted">•••• {c.lastFour} · {c.frozen ? 'Frozen' : 'Active'}</div>
              <button className="link" type="button" onClick={() => { bank.store.freezeCard(c.id, !c.frozen); bank.refresh(); }}>{c.frozen ? 'Unfreeze' : 'Freeze'}</button>
              <button className="link" type="button" onClick={() => { bank.store.replaceCard(c.id); bank.refresh(); }}>Replace card</button>
            </div>
          ))
        ) : null}
        {page === 'travel' ? (
          <>
            <label className="field">Destinations<input value={text} onChange={(e) => setText(e.target.value)} /></label>
            <PrimaryButton title="Save travel notice" onClick={() => {
              try { setMsg(bank.store.travel(text, '2026-08-20', '2026-08-30')); bank.refresh(); }
              catch (e) { setMsg(e instanceof Error ? e.message : 'Failed'); }
            }} />
          </>
        ) : null}
        {page === 'docs' ? bank.snapshot.documents.map((d) => (
          <div key={d.id} className="card">{d.title}<div className="muted">{d.category} · {d.postedOn}</div></div>
        )) : null}
        {page === 'contact' ? (
          <>
            <p>Member service hours (demo): Mon–Fri 8:00 a.m.–6:00 p.m. CT</p>
            <a className="btn" href="tel:5550100199">Call (555) 010-0199</a>
            <label className="field">Subject<input value={text} onChange={(e) => setText(e.target.value)} /></label>
            <PrimaryButton title="Send message" onClick={() => { try { setMsg(bank.store.message(text || 'Help', 'Demo message')); bank.refresh(); } catch (e) { setMsg(e instanceof Error ? e.message : 'Failed'); } }} />
          </>
        ) : null}
        {page === 'atm' ? (
          <>
            <div className="card">HQ Branch · 100 Public Safety Way · Mon–Fri 9–5</div>
            <div className="card">North ATM · 800 Patrol Ave · 24 hours</div>
            <div className="card">Hospital kiosk ATM · 12 Mercy Plaza · 24 hours</div>
          </>
        ) : null}
        {page === 'overdraft' ? (
          <label className="toggle">
            <input type="checkbox" checked={bank.snapshot.overdraftEnabled} onChange={(e) => { bank.store.state.overdraftEnabled = e.target.checked; bank.refresh(); }} />
            Courtesy pay / overdraft (demo)
          </label>
        ) : null}
        {page === 'security' ? (
          <p className="muted">On iOS, PIN is hashed in Keychain and Face ID uses LocalAuthentication. This browser preview uses in-memory PIN and a simulated Face ID button.</p>
        ) : null}
        {page === 'alerts' ? <p className="muted">Login, low balance, transfer, deposit, bill, loan, document, and travel alerts are delivered to the in-app inbox in this demo.</p> : null}
        {page === 'scheduled' ? (
          bank.snapshot.transfers.filter((t) => t.status === 'scheduled').length === 0
            ? <p className="muted">No scheduled transfers. Schedule one from Transfer.</p>
            : bank.snapshot.transfers.filter((t) => t.status === 'scheduled').map((t) => (
              <div key={t.id} className="card">{t.fromLabel} → {t.toLabel} · {formatMoney(t.amountCents)}</div>
            ))
        ) : null}
        {msg ? <p className="success">Confirmation {msg}</p> : null}
      </div>
    </div>
  );
}

function BillBlock(): ReactElement {
  const bank = useBank();
  const senders = bank.snapshot.accounts.filter((a) => a.kind === 'checking' || a.kind === 'savings');
  const [payeeId, setPayeeId] = useState(bank.snapshot.payees[0]?.id ?? '');
  const [fromId, setFromId] = useState(senders[0]?.id ?? '');
  const [amount, setAmount] = useState('');
  const [name, setName] = useState('');
  const [msg, setMsg] = useState('');

  return (
    <>
      {bank.snapshot.payees.map((p) => <div key={p.id} className="card">{p.name}</div>)}
      <label className="field">New payee<input value={name} onChange={(e) => setName(e.target.value)} /></label>
      <button className="link" type="button" onClick={() => { bank.store.addPayee(name); setName(''); bank.refresh(); }}>Add payee</button>
      <label className="field">Payee
        <select value={payeeId} onChange={(e) => setPayeeId(e.target.value)}>
          {bank.snapshot.payees.map((p) => <option key={p.id} value={p.id}>{p.name}</option>)}
        </select>
      </label>
      <label className="field">From
        <select value={fromId} onChange={(e) => setFromId(e.target.value)}>
          {senders.map((a) => <option key={a.id} value={a.id}>{a.name}</option>)}
        </select>
      </label>
      <label className="field">Amount<input value={amount} onChange={(e) => setAmount(e.target.value)} /></label>
      <PrimaryButton title="Pay bill" onClick={() => {
        try {
          const bill = bank.store.payBill(payeeId, fromId, amount, null);
          setMsg(bill.confirmation);
          bank.refresh();
        } catch (e) {
          setMsg(e instanceof Error ? e.message : 'Failed');
        }
      }} />
      {msg ? <p className="success">{msg}</p> : null}
      {bank.snapshot.bills.map((b) => (
        <div key={b.id} className="card">{b.payeeName} · {formatMoney(b.amountCents)} · {b.status}</div>
      ))}
    </>
  );
}
