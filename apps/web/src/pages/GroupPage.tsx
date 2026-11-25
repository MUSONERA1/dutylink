import { useQuery } from '@tanstack/react-query';
import {
  Alert,
  Chip,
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
import type { Duty, GroupMember } from '../api/types';
import { useGroup } from '../auth/GroupContext';
import { HeroBanner } from '../components/HeroBanner';

/** Members with their roles, and the duties with posts and shifts (read-only here; edit on the phone). */
export function GroupPage() {
  const { t } = useTranslation();
  const { group } = useGroup();
  const members = useQuery({
    queryKey: ['members', group?.id],
    enabled: !!group,
    queryFn: () => rpc<GroupMember[]>('list_group_members', { p_group: group!.id }),
  });
  const duties = useQuery({
    queryKey: ['duties', group?.id],
    enabled: !!group,
    queryFn: () => rpc<Duty[]>('get_duty_tree', { p_group: group!.id }),
  });

  return (
    <Stack spacing={3}>
      <HeroBanner title={group?.name ?? t('menu.group')}>
        <Typography sx={{ color: 'inherit' }}>
          {group?.community_name ? `${group.community_name} · ` : ''}
          {group ? `${group.member_count} ${t('group.members', 'members')}` : ''}
        </Typography>
      </HeroBanner>
      {!group && (
        <Alert severity="info">{t('common.noGroup', 'You are not in a group yet.')}</Alert>
      )}
      {(members.error || duties.error) && (
        <Alert severity="error">{friendlyError(members.error ?? duties.error)}</Alert>
      )}

      {group && (
        <Paper variant="outlined">
          <Typography variant="h6" sx={{ p: 2 }}>
            {t('group.members', 'Members')}
          </Typography>
          <Table size="small">
            <TableHead>
              <TableRow>
                <TableCell>{t('group.name', 'Name')}</TableCell>
                <TableCell>{t('group.rank', 'Rank')}</TableCell>
                <TableCell>{t('group.role', 'Role')}</TableCell>
                <TableCell>{t('group.tags', 'Qualifications')}</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {(members.data ?? []).map((m) => (
                <TableRow key={m.user_id}>
                  <TableCell>{m.display_name}</TableCell>
                  <TableCell>{m.rank_title ?? ''}</TableCell>
                  <TableCell>
                    {m.is_admin ? t('group.admin', 'Admin') : (m.role_name ?? '')}
                  </TableCell>
                  <TableCell>
                    {(m.qualification_tags ?? []).map((tag) => (
                      <Chip key={tag} size="small" label={tag} sx={{ mr: 0.5 }} />
                    ))}
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </Paper>
      )}

      {group && (
        <Paper variant="outlined" sx={{ p: 2 }}>
          <Typography variant="h6" gutterBottom>
            {t('group.duties', 'Duties')}
          </Typography>
          <Stack spacing={2}>
            {(duties.data ?? []).map((d) => (
              <div key={d.id}>
                <Typography sx={{ fontWeight: 700, borderLeft: `6px solid ${d.color}`, pl: 1 }}>
                  {d.name}
                </Typography>
                {d.posts.map((p) => (
                  <Typography key={p.id} variant="body2" color="text.secondary" sx={{ pl: 2 }}>
                    {p.name}:{' '}
                    {p.shifts
                      .map(
                        (s) =>
                          `${s.name} ${s.start_time.slice(0, 5)}-${s.end_time.slice(0, 5)} ×${s.manpower}`,
                      )
                      .join(', ')}
                  </Typography>
                ))}
              </div>
            ))}
          </Stack>
        </Paper>
      )}
    </Stack>
  );
}
