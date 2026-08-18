import type { ReactElement } from 'react';
import { useBank } from '../BankContext';

interface InboxScreenProps {
  onClose: () => void;
}

export function InboxScreen({ onClose }: InboxScreenProps): ReactElement {
  const bank = useBank();

  return (
    <div className="screen">
      <div className="nav">
        <button className="link" type="button" onClick={onClose}>Close</button>
        <h1>Inbox</h1>
        <span style={{ width: 44 }} />
      </div>
      <div className="pad">
        {bank.snapshot.inbox.length === 0 ? <p className="muted">No alerts yet.</p> : null}
        {bank.snapshot.inbox.map((item) => (
          <button
            key={item.id}
            className="card"
            type="button"
            style={{ width: '100%', textAlign: 'left', border: 0 }}
            onClick={() => {
              bank.store.markRead(item.id);
              bank.refresh();
            }}
          >
            <strong>{item.title}</strong>
            {!item.read ? <span className="muted"> Unread</span> : null}
            <div className="muted">{item.body}</div>
            <div className="muted">{item.createdOn}</div>
          </button>
        ))}
      </div>
    </div>
  );
}
