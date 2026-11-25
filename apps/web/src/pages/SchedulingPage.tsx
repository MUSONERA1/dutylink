import { Link as RouterLink } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { Alert, Card, CardActionArea, CardContent, Chip, Stack, Typography } from '@mui/material';
import { useTranslation } from 'react-i18next';
import { friendlyError, rpc } from '../api/rpc';
import type { ScheduleSummary } from '../api/types';
import { useGroup } from '../auth/GroupContext';
import { HeroBanner } from '../components/HeroBanner';

/** The schedules of the selected group; `joint` shows only the joint ones (menu: Joint duties). */
export function SchedulingPage({ joint = false }: { joint?: boolean }) {
  const { t } = useTranslation();
  const { group, loading } = useGroup();
  const q = useQuery({
    queryKey: ['schedules', group?.id],
    enabled: !!group,
    queryFn: () => rpc<ScheduleSummary[]>('list_schedules', { p_group: group!.id }),
  });
  const rows = (q.data ?? []).filter((s) => (joint ? s.kind === 'JOINT' : true));

  return (
    <Stack spacing={3}>
      <HeroBanner title={t(joint ? 'menu.joint' : 'menu.scheduling')}>
        <Typography sx={{ color: 'inherit' }}>{group?.name ?? ''}</Typography>
      </HeroBanner>
      {!loading && !group && (
        <Alert severity="info">{t('common.noGroup', 'You are not in a group yet.')}</Alert>
      )}
      {q.error && <Alert severity="error">{friendlyError(q.error)}</Alert>}
      {group && !q.isLoading && rows.length === 0 && (
        <Typography color="text.secondary">{t('scheduling.none', 'No schedules yet.')}</Typography>
      )}
      {rows.map((s) => (
        <Card key={s.id} variant="outlined">
          <CardActionArea component={RouterLink} to={`/scheduling/${s.id}`}>
            <CardContent>
              <Stack
                direction="row"
                spacing={1}

                useFlexGap
                sx={{ alignItems: 'center', flexWrap: 'wrap' }}
              >
                <Typography variant="h6">{s.name}</Typography>
                <Chip size="small" label={s.status} />
                {s.kind === 'JOINT' && (
                  <Chip size="small" color="secondary" label={t('menu.joint')} />
                )}
              </Stack>
              <Typography color="text.secondary">
                {s.start_date} – {s.end_date} · {s.filled_count}/{s.slot_count} ·{' '}
                {s.duty_names.join(', ')}
              </Typography>
            </CardContent>
          </CardActionArea>
        </Card>
      ))}
    </Stack>
  );
}
