import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  Alert,
  Paper,
  Stack,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableRow,
  TextField,
  Typography,
} from '@mui/material';
import { useTranslation } from 'react-i18next';
import { friendlyError, rpc } from '../api/rpc';
import type { MemberStatsRow } from '../api/types';
import { useGroup } from '../auth/GroupContext';
import { HeroBanner } from '../components/HeroBanner';

const day = (d: Date) => d.toISOString().slice(0, 10);

/** Member statistics for a period (needs the View statistics responsibility). */
export function ReportsPage() {
  const { t } = useTranslation();
  const { group, can } = useGroup();
  const today = new Date();
  const [from, setFrom] = useState(day(new Date(today.getTime() - 30 * 86400000)));
  const [to, setTo] = useState(day(today));
  const allowed = can('VIEW_STATS');
  const q = useQuery({
    queryKey: ['stats', group?.id, from, to],
    enabled: !!group && allowed,
    queryFn: () =>
      rpc<MemberStatsRow[]>('list_member_stats', { p_group: group!.id, p_from: from, p_to: to }),
  });
  return (
    <Stack spacing={3}>
      <HeroBanner title={t('menu.reports')}>
        <Typography sx={{ color: 'inherit' }}>{group?.name ?? ''}</Typography>
      </HeroBanner>
      {group && !allowed && (
        <Alert severity="info">
          {t('reports.noAccess', 'Statistics are only for leaders with that responsibility.')}
        </Alert>
      )}
      {q.error && <Alert severity="error">{friendlyError(q.error)}</Alert>}
      {allowed && (
        <>
          <Stack direction="row" spacing={2}>
            <TextField
              type="date"
              label={t('reports.from', 'From')}
              value={from}
              onChange={(e) => setFrom(e.target.value)}
              slotProps={{ inputLabel: { shrink: true } }}
            />
            <TextField
              type="date"
              label={t('reports.to', 'To')}
              value={to}
              onChange={(e) => setTo(e.target.value)}
              slotProps={{ inputLabel: { shrink: true } }}
            />
          </Stack>
          <Paper variant="outlined" sx={{ overflow: 'auto' }}>
            <Table size="small">
              <TableHead>
                <TableRow>
                  <TableCell>{t('group.name', 'Name')}</TableCell>
                  <TableCell align="right">{t('reports.times', 'Times scheduled')}</TableCell>
                  <TableCell align="right">{t('reports.hours', 'Hours')}</TableCell>
                  <TableCell align="right">{t('reports.free', 'Days free')}</TableCell>
                  <TableCell align="right">{t('reports.tasksDone', 'Tasks done')}</TableCell>
                  <TableCell align="right">{t('reports.tasksOverdue', 'Overdue')}</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {(q.data ?? []).map((r) => (
                  <TableRow key={r.user_id}>
                    <TableCell>{r.display_name}</TableCell>
                    <TableCell align="right">{r.times_scheduled}</TableCell>
                    <TableCell align="right">{Number(r.hours).toFixed(1)}</TableCell>
                    <TableCell align="right">{r.days_not_scheduled}</TableCell>
                    <TableCell align="right">{r.tasks_done}</TableCell>
                    <TableCell align="right">
                      {r.tasks_overdue > 0 ? `⚠ ${r.tasks_overdue}` : 0}
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </Paper>
        </>
      )}
    </Stack>
  );
}
