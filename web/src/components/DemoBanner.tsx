import type { ReactElement } from 'react';

interface DemoBannerProps {
  compact?: boolean;
}

export function DemoBanner({ compact = false }: DemoBannerProps): ReactElement {
  return (
    <div className="demo" role="status">
      {compact
        ? 'DEMO — not a real credit union'
        : 'DEMO APP — Not a real financial institution. Fake data. Not NCUA insured.'}
    </div>
  );
}
