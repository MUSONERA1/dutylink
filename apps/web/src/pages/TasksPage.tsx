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
  Typography,
} from '@mui/material';
import { useTranslation } from 'react-i18next';
import { friendlyError, rpc } from '../api/rpc';
import type { TaskRow } from '../api/types';
import { useGroup } from '../auth/GroupContext';
import { HeroBanner } from '../components/HeroBanner';

/** The task table with progress counts per task. */
export function TasksPage() {
  const { t } = useTranslation();
  const { group } = useGroup();
  const q = useQuery({
    queryKey: ['tasks', group?.id],
    enabled: !!group,
    queryFn: () => rpc<TaskRow[]>('list_tasks', { p_group: group!.id }),
  });
  return (
    <Stack spacing={3}>
      <HeroBanner title={t('menu.tasks')}>
        <Typography sx={{ color: 'inherit' }}>{group?.name ?? ''}</Typography>
      </HeroBanner>
      {q.error && <Alert severity="error">{friendlyError(q.error)}</Alert>}
      <Paper variant="outlined" sx={{ overflow: 'auto' }}>
        <Table size="small">
          <TableHead>
            <TableRow>
              <TableCell>{t('tasks.title', 'Task')}</TableCell>
              <TableCell>{t('tasks.timing', 'When')}</TableCell>
              <TableCell>{t('tasks.mode', 'Assigned')}</TableCell>
              <TableCell align="right">{t('tasks.done', 'Done')}</TableCell>
              <TableCell align="right">{t('tasks.pending', 'Pending')}</TableCell>
              <TableCell align="right">{t('tasks.overdue', 'Overdue')}</TableCell>
            </TableRow>
          </TableHead>
          <TableBody>
            {(q.data ?? []).map((r) => (
              <TableRow key={r.id} sx={{ opacity: r.active ? 1 : 0.5 }}>
                <TableCell>
                  {r.priority === 'HIGH' ? '! ' : ''}
                  {r.title}
                </TableCell>
                <TableCell>
                  {r.timing === 'ONCE'
                    ? t('tasks.once', 'One-time')
                    : t('tasks.routine', 'Routine')}
                </TableCell>
                <TableCell>{r.assign_mode}</TableCell>
                <TableCell align="right">{r.done_count ?? 0}</TableCell>
                <TableCell align="right">{r.pending_count ?? 0}</TableCell>
                <TableCell align="right">
                  {(r.overdue_count ?? 0) > 0 ? `⚠ ${r.overdue_count}` : 0}
                </TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </Paper>
    </Stack>
  );
}
