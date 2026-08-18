import { useState, type ReactElement } from 'react';
import { Eye, EyeOff, Info, ScanFace, Users } from 'lucide-react';
import { DEMO_PASS, DEMO_USER, useBank } from '../BankContext';
import { DemoBanner } from '../components/DemoBanner';
import { PrimaryButton } from '../components/PrimaryButton';

export function LoginScreen(): ReactElement {
  const bank = useBank();
  const [password, setPassword] = useState('');
  const [show, setShow] = useState(false);
  const [info, setInfo] = useState(false);

  return (
    <div className="screen">
      <div className="hero">
        <button className="info" type="button" aria-label="Demo information" onClick={() => setInfo(true)}>
          <Info size={20} />
        </button>
        <div className="mark" aria-hidden>X</div>
        <div>X CREDIT UNION</div>
        <div className="muted" style={{ color: '#dbe4f0' }}>First responders • Prototype</div>
      </div>
      <div className="sheet">
        <DemoBanner compact />
        <label className="field">
          Username
          <span className="row">
            <input
              value={bank.username}
              onChange={(e) => bank.setUsername(e.target.value)}
              autoComplete="username"
              aria-label="Username"
            />
            <button className="btn icon" type="button" aria-label="Use saved demo username" onClick={() => bank.setUsername(DEMO_USER)}>
              <Users size={18} />
            </button>
          </span>
        </label>
        <label className="field">
          Password
          <span className="row">
            <input
              type={show ? 'text' : 'password'}
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              autoComplete="current-password"
              aria-label="Password"
            />
            <button className="icon-btn" type="button" aria-label={show ? 'Hide password' : 'Show password'} onClick={() => setShow(!show)}>
              {show ? <EyeOff size={18} /> : <Eye size={18} />}
            </button>
          </span>
        </label>
        <label className="toggle">
          <input type="checkbox" checked={bank.remember} onChange={(e) => bank.setRemember(e.target.checked)} />
          Remember username on this device
        </label>
        {bank.error ? <p className="error" role="alert">{bank.error}</p> : null}
        <div className="row">
          <PrimaryButton title="Sign in" busy={bank.busy} disabled={!bank.username || !password} onClick={() => bank.signIn(password)} />
          <button className="btn icon" type="button" aria-label="Sign in with Face ID" onClick={() => bank.unlockBio()}>
            <ScanFace size={22} />
          </button>
        </div>
        <p className="center"><button className="link" type="button" onClick={() => window.alert(`If this username exists, a reset SMS was sent. Demo code for ${DEMO_USER}: 123456`)}>Forgot username/password?</button></p>
        <p className="center muted">Don&apos;t have an account? Enrollment is a demo form only — use {DEMO_USER}.</p>
        <p className="center muted">Demo routing number: 000000000<br />Prototype — not a real credit union. Not NCUA insured.</p>
      </div>
      {info ? (
        <dialog open className="card" style={{ position: 'absolute', inset: '20% 16px auto', zIndex: 5 }}>
          <p>Pitch demo login</p>
          <p>Username: {DEMO_USER}<br />Password: {DEMO_PASS}</p>
          <p>After password, a 6-digit SMS code appears on the next screen. Do not use real credentials.</p>
          <PrimaryButton title="Close" onClick={() => setInfo(false)} />
        </dialog>
      ) : null}
    </div>
  );
}
