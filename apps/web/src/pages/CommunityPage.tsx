import { useQuery } from '@tanstack/react-query';
import { Alert, Card, CardContent, Stack, Typography } from '@mui/material';
import { useTranslation } from 'react-i18next';
import { friendlyError, rpc } from '../api/rpc';
import type { CommunitySummary } from '../api/types';
import { HeroBanner } from '../components/HeroBanner';

/** The communities the person belongs to (managed on the phone). */
export function CommunityPage() {
  const { t } = useTranslation();
  const q = useQuery({
    queryKey: ['communities'],
    queryFn: () => rpc<CommunitySummary[]>('list_my_communities'),
  });
  return (
    <Stack spacing={3}>
      <HeroBanner title={t('menu.community')} />
      {q.error && <Alert severity="error">{friendlyError(q.error)}</Alert>}
      {q.data?.length === 0 && (
        <Typography color="text.secondary">
          {t('community.none', 'You are not in a community.')}
        </Typography>
      )}
      {(q.data ?? []).map((c) => (
        <Card key={c.id} variant="outlined">
          <CardContent>
            <Typography variant="h6">{c.name}</Typography>
            {c.description && <Typography color="text.secondary">{c.description}</Typography>}
          </CardContent>
        </Card>
      ))}
    </Stack>
  );
}
