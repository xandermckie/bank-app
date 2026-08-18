import type { ReactElement } from 'react';

interface PrimaryButtonProps {
  title: string;
  onClick: () => void;
  disabled?: boolean;
  busy?: boolean;
  className?: string;
}

export function PrimaryButton({
  title,
  onClick,
  disabled = false,
  busy = false,
  className = '',
}: PrimaryButtonProps): ReactElement {
  return (
    <button className={`btn ${className}`} type="button" onClick={onClick} disabled={disabled || busy}>
      {busy ? 'Working…' : title}
    </button>
  );
}
