import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { Alert, Button, CircularProgress, Stack, Typography } from '@mui/material';
import { checkHealth } from './health';

/** Shows "API connected" when public.health() succeeds. */
export function ApiStatus() {
  const { t } = useTranslation();
  const { isPending, isError, error, isFetching, refetch } = useQuery({
    queryKey: ['health'],
    queryFn: () => checkHealth(),
    retry: false,
    refetchInterval: 30_000,
  });

  if (isPending) {
    return (
      <Stack direction="row" spacing={1} sx={{ alignItems: 'center' }} role="status">
        <CircularProgress size={16} />
        <Typography variant="body2">{t('api.checking')}</Typography>
      </Stack>
    );
  }

  if (isError) {
    return (
      <Alert
        severity="error"
        action={
          <Button color="inherit" size="small" onClick={() => refetch()} disabled={isFetching}>
            {t('api.retry')}
          </Button>
        }
      >
        <strong>{t('api.unreachable')}</strong>
        <Typography variant="body2">{error.message}</Typography>
      </Alert>
    );
  }

  return <Alert severity="success">{t('api.connected')}</Alert>;
}
