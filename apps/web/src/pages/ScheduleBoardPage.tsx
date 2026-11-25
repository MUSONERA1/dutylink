import { useEffect, useMemo, useState, type DragEvent } from 'react';
import { Link as RouterLink, useParams } from 'react-router-dom';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import {
  Alert,
  Box,
  Button,
  Chip,
  Drawer,
  List,
  ListItemButton,
  ListItemText,
  Paper,
  Stack,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableRow,
  Tooltip,
  Typography,
} from '@mui/material';
import AutoFixHighIcon from '@mui/icons-material/AutoFixHigh';
import LockIcon from '@mui/icons-material/Lock';
import ShareIcon from '@mui/icons-material/Share';
import UndoIcon from '@mui/icons-material/Undo';
import RedoIcon from '@mui/icons-material/Redo';
import DownloadIcon from '@mui/icons-material/Download';
import PrintIcon from '@mui/icons-material/Print';
import { useTranslation } from 'react-i18next';
import { friendlyError, rpc } from '../api/rpc';
import type {
  ApplyResult,
  AutoFillResult,
  Board,
  Candidate,
  Op,
  Slot,
  UnscheduledMember,
} from '../api/types';
import { useGroup } from '../auth/GroupContext';
import { HeroBanner } from '../components/HeroBanner';
import { colors } from '../theme';
import {
  History,
  boardDays,
  boardRows,
  dropOp,
  isForeign,
  progress,
  scheduleToCsv,
} from '../lib/board';

/** Candidate states paired with a symbol and a word, never colour alone. */
const STATE_LABEL: Record<string, string> = {
  AVAILABLE: 'Available',
  ASSIGNED_HERE: 'Already here',
  ASSIGNED_ELSEWHERE: 'On another duty',
  UNAVAILABLE: 'Not available',
  NOT_ELIGIBLE: 'Not eligible',
  REST_VIOLATION: 'Rest too short',
  MAX_SHIFTS: 'Too many shifts',
  HAS_TASK: 'Has a task',
};

export function ScheduleBoardPage() {
  const { id = '' } = useParams();
  const { t } = useTranslation();
  const { group, can } = useGroup();
  const qc = useQueryClient();
  const canEdit = can('SCHEDULE') || can('JOINT_SCHEDULE');
  const [history] = useState(() => new History());
  const [, bump] = useState(0);
  const [message, setMessage] = useState<{
    kind: 'error' | 'info' | 'success';
    text: string;
  } | null>(null);
  const [picked, setPicked] = useState<Slot | null>(null);
  const [dragFrom, setDragFrom] = useState<Slot | null>(null);
  const [busy, setBusy] = useState(false);

  const boardQ = useQuery({
    queryKey: ['board', id],
    queryFn: () => rpc<Board>('get_schedule', { p_schedule: id }),
    // Other people's changes show up without a reload.
    refetchInterval: 15000,
  });
  const board = boardQ.data;
  const editable = canEdit && !!board && board.status !== 'ARCHIVED' && !board.locked_by_name;

  // Take the edit lock while the page is open; give it back when leaving.
  useEffect(() => {
    if (!canEdit) return;
    void rpc('acquire_schedule_lock', { p_schedule: id }).catch(() => undefined);
    return () => {
      void rpc('release_schedule_lock', { p_schedule: id }).catch(() => undefined);
    };
  }, [id, canEdit]);

  const days = useMemo(() => (board ? boardDays(board) : []), [board]);
  const rows = useMemo(() => (board ? boardRows(board.slots) : []), [board]);
  const unscheduledQ = useQuery({
    queryKey: ['unscheduled', id, board?.slots.filter((s) => s.user_id).length],
    enabled: !!board && canEdit,
    queryFn: () => rpc<UnscheduledMember[]>('unscheduled_members', { p_schedule: id }),
  });
  const candidatesQ = useQuery({
    queryKey: ['candidates', picked?.id],
    enabled: !!picked,
    queryFn: () =>
      rpc<Candidate[]>('get_slot_candidates', { p_slot: picked!.id, p_group: group?.id }),
  });

  function refresh() {
    void qc.invalidateQueries({ queryKey: ['board', id] });
    void qc.invalidateQueries({ queryKey: ['unscheduled', id] });
  }

  /** Sends a batch; the server checks every rule and returns the batch that takes it back. */
  async function apply(ops: Op[], opts: { record?: boolean; override?: string } = {}) {
    setBusy(true);
    setMessage(null);
    try {
      const r = await rpc<ApplyResult>('apply_assignments', {
        p_schedule: id,
        p_ops: ops,
        p_override_reason: opts.override ?? null,
      });
      if (!r.applied) {
        setMessage({
          kind: 'error',
          text:
            t('board.rejected', 'The change breaks a rule, so it was not made: ') +
            r.problems
              .flatMap((p) => p.problems.map((x) => String(x.code ?? x.message ?? '')))
              .join(', '),
        });
        return null;
      }
      if (opts.record !== false) history.record(r.inverse);
      bump((n) => n + 1);
      refresh();
      return r;
    } catch (e) {
      setMessage({ kind: 'error', text: friendlyError(e) });
      return null;
    } finally {
      setBusy(false);
    }
  }

  async function undo() {
    const batch = history.nextUndo();
    if (!batch) return;
    const r = await apply(batch, { record: false });
    if (r) history.undone(r.inverse);
    bump((n) => n + 1);
  }
  async function redo() {
    const batch = history.nextRedo();
    if (!batch) return;
    const r = await apply(batch, { record: false });
    if (r) history.redone(r.inverse);
    bump((n) => n + 1);
  }

  async function autoFill() {
    setBusy(true);
    try {
      const r = await rpc<AutoFillResult>('auto_fill_schedule', {
        p_schedule: id,
        p_options: { only_empty: true },
      });
      history.record(r.inverse);
      setMessage({
        kind: r.unfilled.length ? 'info' : 'success',
        text: t('board.autoFilled', 'Filled {{filled}} slots, {{open}} left open.', {
          filled: r.filled,
          open: r.unfilled.length,
        }),
      });
      refresh();
    } catch (e) {
      setMessage({ kind: 'error', text: friendlyError(e) });
    } finally {
      setBusy(false);
    }
  }

  async function share() {
    try {
      await rpc('share_schedule', { p_schedule: id });
      setMessage({ kind: 'success', text: t('board.shared', 'Schedule shared with the group.') });
      refresh();
    } catch (e) {
      setMessage({ kind: 'error', text: friendlyError(e) });
    }
  }

  function exportCsv() {
    if (!board) return;
    const blob = new Blob(['﻿' + scheduleToCsv(board)], { type: 'text/csv;charset=utf-8' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = `${board.name}.csv`;
    a.click();
    URL.revokeObjectURL(a.href);
  }

  function onDrop(e: DragEvent, to: Slot) {
    e.preventDefault();
    const from = dragFrom;
    setDragFrom(null);
    if (!from || !editable || isForeign(board!, from) || isForeign(board!, to)) return;
    const op = dropOp(from, to);
    if (op) void apply([op]);
  }

  if (boardQ.isLoading) return <Typography>{t('common.loading', 'Loading…')}</Typography>;
  if (boardQ.error || !board) {
    return <Alert severity="error">{friendlyError(boardQ.error)}</Alert>;
  }

  const prog = progress(board.slots);

  return (
    <Stack spacing={2}>
      <HeroBanner title={board.name}>
        <Typography sx={{ color: 'inherit' }}>
          {board.start_date} – {board.end_date} · {prog.filled}/{prog.total}{' '}
          {t('board.filled', 'filled')} · {board.status}
        </Typography>
      </HeroBanner>

      {board.locked_by_name && !board.locked_by_me && (
        <Alert severity="warning" icon={<LockIcon />}>
          {t('board.lockedBy', 'Being edited by {{name}}. You can look but not change.', {
            name: board.locked_by_name,
          })}
        </Alert>
      )}
      {message && <Alert severity={message.kind}>{message.text}</Alert>}

      <Stack
        direction="row"
        spacing={1}
        useFlexGap
        sx={{ flexWrap: 'wrap', '@media print': { display: 'none' } }}
      >
        <Button component={RouterLink} to="/scheduling">
          {t('common.back', 'Back')}
        </Button>
        {editable && (
          <>
            <Button
              startIcon={<UndoIcon />}
              disabled={!history.canUndo || busy}
              onClick={() => void undo()}
            >
              {t('board.undo', 'Undo')}
            </Button>
            <Button
              startIcon={<RedoIcon />}
              disabled={!history.canRedo || busy}
              onClick={() => void redo()}
            >
              {t('board.redo', 'Redo')}
            </Button>
            <Button
              variant="contained"
              startIcon={<AutoFixHighIcon />}
              disabled={busy}
              onClick={() => void autoFill()}
            >
              {t('board.autoFill', 'Auto-fill')}
            </Button>
            {board.status === 'DRAFT' && (
              <Button variant="contained" startIcon={<ShareIcon />} onClick={() => void share()}>
                {t('board.share', 'Share')}
              </Button>
            )}
          </>
        )}
        <Button startIcon={<DownloadIcon />} onClick={exportCsv}>
          CSV
        </Button>
        <Button startIcon={<PrintIcon />} onClick={() => window.print()}>
          {t('board.print', 'Print')}
        </Button>
      </Stack>

      <Paper variant="outlined" sx={{ overflow: 'auto', maxHeight: '70vh' }}>
        <Table size="small" stickyHeader aria-label={board.name}>
          <TableHead>
            <TableRow>
              <TableCell sx={{ position: 'sticky', left: 0, zIndex: 3, minWidth: 180 }}>
                {t('board.postShift', 'Post / shift')}
              </TableCell>
              {days.map((d) => (
                <TableCell key={d} sx={{ minWidth: 130 }}>
                  {d}
                </TableCell>
              ))}
            </TableRow>
          </TableHead>
          <TableBody>
            {rows.map((r) => (
              <TableRow key={r.key}>
                <TableCell
                  sx={{
                    position: 'sticky',
                    left: 0,
                    backgroundColor: colors.white,
                    borderLeft: `6px solid ${r.color}`,
                    zIndex: 1,
                  }}
                >
                  <Typography variant="body2" sx={{ fontWeight: 700 }}>
                    {r.post}
                  </Typography>
                  <Typography variant="caption" color="text.secondary">
                    {r.shift} · {r.time}
                  </Typography>
                </TableCell>
                {days.map((d) => (
                  <TableCell key={d} sx={{ verticalAlign: 'top', p: 0.5 }}>
                    <Stack spacing={0.5}>
                      {(r.byDate.get(d) ?? []).map((s) => (
                        <SlotCell
                          key={s.id}
                          slot={s}
                          foreign={isForeign(board, s)}
                          editable={editable}
                          revised={
                            board.status === 'SHARED' &&
                            s.changed_rev > 0 &&
                            s.changed_rev === board.published_revision
                          }
                          onPick={() => setPicked(s)}
                          onDragStart={() => setDragFrom(s)}
                          onDrop={(e) => onDrop(e, s)}
                        />
                      ))}
                    </Stack>
                  </TableCell>
                ))}
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </Paper>

      {canEdit && (unscheduledQ.data?.length ?? 0) > 0 && (
        <Paper variant="outlined" sx={{ p: 2 }}>
          <Typography variant="subtitle1" sx={{ fontWeight: 700 }}>
            {t('board.notScheduled', 'Not scheduled')}
          </Typography>
          <Stack direction="row" spacing={1} useFlexGap sx={{ flexWrap: 'wrap', mt: 1 }}>
            {unscheduledQ.data!.map((m) => (
              <Chip
                key={m.user_id}
                label={
                  m.availability === 'AVAILABLE'
                    ? m.display_name
                    : `${m.display_name} (${m.availability.toLowerCase()})`
                }
              />
            ))}
          </Stack>
        </Paper>
      )}

      <Drawer anchor="right" open={!!picked} onClose={() => setPicked(null)}>
        <Box
          sx={{ width: 340, p: 2 }}
          role="complementary"
          aria-label={t('board.candidates', 'Candidates')}
        >
          {picked && (
            <>
              <Typography variant="h6">{picked.post_name}</Typography>
              <Typography color="text.secondary" gutterBottom>
                {picked.shift_name} · {picked.date} · {picked.start_local}-{picked.end_local}
              </Typography>
              {picked.user_name && (
                <Stack
                  direction="row"
                  sx={{ alignItems: 'center', justifyContent: 'space-between', mb: 1 }}
                >
                  <Typography>{picked.user_name}</Typography>
                  {editable && !isForeign(board, picked) && (
                    <Button
                      color="error"
                      onClick={async () => {
                        if (await apply([{ op: 'remove', slot: picked.id }])) setPicked(null);
                      }}
                    >
                      {t('board.remove', 'Remove')}
                    </Button>
                  )}
                </Stack>
              )}
              {editable && !isForeign(board, picked) && (
                <List dense>
                  {(candidatesQ.data ?? []).map((c) => {
                    const ok = c.state === 'AVAILABLE';
                    return (
                      <ListItemButton
                        key={c.user_id}
                        disabled={c.state === 'ASSIGNED_HERE'}
                        onClick={async () => {
                          if (await apply([{ op: 'assign', slot: picked.id, user: c.user_id }]))
                            setPicked(null);
                        }}
                      >
                        <ListItemText
                          primary={`${ok ? '✓' : '⚠'} ${c.display_name}`}
                          secondary={`${STATE_LABEL[c.state] ?? c.state} · ${c.duties_in_schedule}`}
                        />
                      </ListItemButton>
                    );
                  })}
                </List>
              )}
            </>
          )}
        </Box>
      </Drawer>
    </Stack>
  );
}

function SlotCell(props: {
  slot: Slot;
  foreign: boolean;
  editable: boolean;
  revised: boolean;
  onPick(): void;
  onDragStart(): void;
  onDrop(e: DragEvent): void;
}) {
  const { slot: s, foreign, editable, revised } = props;
  const draggable = editable && !foreign && !!s.user_id && !s.locked;
  const warn = !!s.user_id && s.warnings.length > 0;
  return (
    <Tooltip title={warn ? s.warnings.map((w) => w.code).join(', ') : ''}>
      <Box
        role="button"
        tabIndex={0}
        draggable={draggable}
        onClick={props.onPick}
        onKeyDown={(e) => (e.key === 'Enter' || e.key === ' ') && props.onPick()}
        onDragStart={props.onDragStart}
        onDragOver={(e) => editable && e.preventDefault()}
        onDrop={props.onDrop}
        aria-label={`${s.post_name} ${s.shift_name} ${s.date}: ${s.user_name ?? 'open'}`}
        sx={{
          px: 1,
          py: 0.5,
          minHeight: 36,
          borderRadius: 1,
          cursor: draggable ? 'grab' : 'pointer',
          border: `1px ${s.user_id ? 'solid' : 'dashed'} ${colors.borderSoft}`,
          backgroundColor: foreign ? colors.surfaceSoft : colors.white,
          fontSize: 13,
        }}
      >
        {s.locked && <LockIcon sx={{ fontSize: 12, mr: 0.5 }} />}
        {s.user_name ?? <em>open</em>}
        {foreign && s.member_group_name ? ` · ${s.member_group_name}` : ''}
        {warn ? ' ⚠' : ''}
        {revised ? ' ●' : ''}
      </Box>
    </Tooltip>
  );
}
