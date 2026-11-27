import { useQuery } from '@tanstack/react-query';
import {
  Alert,
  Box,
  Card,
  CardContent,
  Chip,
  LinearProgress,
  Stack,
  Typography,
} from '@mui/material';
import { useTranslation } from 'react-i18next';
import { friendlyError, rpc } from '../api/rpc';
import type { CommunityOverview, CommunitySummary } from '../api/types';
import { HeroBanner } from '../components/HeroBanner';

/** How much of a day is covered, as a percentage: 100 when nothing is required. */
function coverage(filled: number, required: number): number {
  return required === 0 ? 100 : Math.round((filled / required) * 100);
}

function Bar({ filled, required, warn }: { filled: number; required: number; warn?: boolean }) {
  return (
    <LinearProgress
      variant="determinate"
      value={coverage(filled, required)}
      color={warn ? 'warning' : 'primary'}
      sx={{ height: 8, borderRadius: 4 }}
    />
  );
}

/** The community at a glance for its admin: today's coverage per group, open places, who is away. */
export function CommunityOverviewCard({ communityId }: { communityId: string }) {
  const { t } = useTranslation();
  const q = useQuery({
    queryKey: ['community-overview', communityId],
    queryFn: () => rpc<CommunityOverview>('community_overview', { p_community: communityId }),
  });
  if (q.error) return <Alert severity="error">{friendlyError(q.error)}</Alert>;
  if (!q.data) return null;
  const { totals, groups } = q.data;
  return (
    <Box data-testid="community-overview" sx={{ mt: 2 }}>
      <Typography variant="subtitle1" sx={{ fontWeight: 700 }}>
        {t('community.today', 'Today in the community')}
      </Typography>
      {totals.required === 0 ? (
        <Typography color="text.secondary">
          {t('community.noPlaces', 'No places to fill today.')}
        </Typography>
      ) : (
        <>
          <Stack direction="row" sx={{ mt: 1, justifyContent: 'space-between' }}>
            <Typography>{t('community.covered', 'Places filled today')}</Typography>
            <Typography data-testid="overview-total" sx={{ fontWeight: 700 }}>
              {totals.filled} / {totals.required}
            </Typography>
          </Stack>
          <Bar filled={totals.filled} required={totals.required} />
        </>
      )}
      <Stack direction="row" spacing={1} sx={{ mt: 1.5, flexWrap: 'wrap', rowGap: 1 }}>
        <Chip
          label={`${t('community.open', 'Open places')}: ${totals.open_places}`}
          color={totals.open_places > 0 ? 'warning' : 'default'}
          size="small"
        />
        <Chip
          label={`${t('community.away', 'People away')}: ${totals.away}`}
          color={totals.away > 0 ? 'warning' : 'default'}
          size="small"
        />
        <Chip
          label={`${t('community.replace', 'Need a replacement')}: ${totals.needs_replacement}`}
          color={totals.needs_replacement > 0 ? 'warning' : 'default'}
          size="small"
        />
      </Stack>
      {groups.length > 0 && (
        <Stack spacing={1.5} sx={{ mt: 2 }}>
          {groups.map((g) => {
            const issues = g.open_places > 0 || g.away > 0 || g.needs_replacement > 0;
            return (
              <Box key={g.id} data-testid={`overview-group-${g.name}`}>
                <Stack direction="row" sx={{ justifyContent: 'space-between' }}>
                  <Typography sx={{ fontWeight: 600 }}>{g.name}</Typography>
                  <Typography variant="body2" color="text.secondary">
                    {g.required === 0
                      ? t('community.noSchedule', 'No schedule today')
                      : `${g.filled} / ${g.required}`}
                  </Typography>
                </Stack>
                <Bar filled={g.filled} required={g.required} warn={issues} />
                {issues && (
                  <Typography variant="caption" color="text.secondary">
                    {[
                      g.open_places > 0 &&
                        `${t('community.open', 'Open places')}: ${g.open_places}`,
                      g.away > 0 && `${t('community.away', 'People away')}: ${g.away}`,
                      g.needs_replacement > 0 &&
                        `${t('community.replace', 'Need a replacement')}: ${g.needs_replacement}`,
                    ]
                      .filter(Boolean)
                      .join(' · ')}
                  </Typography>
                )}
              </Box>
            );
          })}
        </Stack>
      )}
    </Box>
  );
}

/** The communities the person belongs to; for an admin, today's coverage of each. */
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
            {c.is_admin && <CommunityOverviewCard communityId={c.id} />}
          </CardContent>
        </Card>
      ))}
    </Stack>
  );
}
