import { useQuery } from '@tanstack/react-query';
import { checkHealth } from './health';

/** Shows "API connected" when public.health() succeeds. */
export function ApiStatus() {
  const { isPending, isError, error, isFetching, refetch } = useQuery({
    queryKey: ['health'],
    queryFn: () => checkHealth(),
    retry: false,
    refetchInterval: 30_000,
  });

  if (isPending) return <p role="status">Checking API…</p>;

  if (isError) {
    return (
      <div role="alert" className="status status-error">
        <strong>✕ API unreachable</strong>{' '}
        <button type="button" onClick={() => refetch()} disabled={isFetching}>
          Retry
        </button>
        <div className="detail">{error.message}</div>
      </div>
    );
  }

  return <p className="status status-ok">✓ API connected</p>;
}
