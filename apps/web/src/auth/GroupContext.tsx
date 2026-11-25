import { createContext, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import { useQuery } from '@tanstack/react-query';
import { rpc } from '../api/rpc';
import type { GroupSummary } from '../api/types';

interface GroupValue {
  groups: GroupSummary[];
  loading: boolean;
  group: GroupSummary | undefined;
  select(id: string): void;
  /** What the person may do in the selected group (the server still checks every call). */
  can(permission: string): boolean;
}

const GroupContext = createContext<GroupValue | null>(null);
const KEY = 'dutylink.group';

function stored(): string | null {
  try {
    return localStorage.getItem(KEY);
  } catch {
    return null;
  }
}

export function GroupProvider({ children }: { children: ReactNode }) {
  const groupsQ = useQuery({
    queryKey: ['groups'],
    queryFn: () => rpc<GroupSummary[]>('list_my_groups'),
  });
  const [selected, setSelected] = useState<string | null>(stored);
  const groups = useMemo(() => groupsQ.data ?? [], [groupsQ.data]);
  const group = groups.find((g) => g.id === selected) ?? groups[0];

  const permsQ = useQuery({
    queryKey: ['permissions', group?.id],
    enabled: !!group,
    queryFn: () => rpc<string[]>('my_permissions', { p_group: group!.id }),
  });

  useEffect(() => {
    if (!group) return;
    try {
      localStorage.setItem(KEY, group.id);
    } catch {
      /* private window: not remembered */
    }
  }, [group]);

  const value = useMemo<GroupValue>(() => {
    const perms = new Set(permsQ.data ?? []);
    return {
      groups,
      loading: groupsQ.isLoading,
      group,
      select: setSelected,
      can: (p) => !!group?.is_admin || perms.has(p),
    };
  }, [groups, groupsQ.isLoading, group, permsQ.data]);
  return <GroupContext.Provider value={value}>{children}</GroupContext.Provider>;
}

export function useGroup(): GroupValue {
  const v = useContext(GroupContext);
  if (!v) throw new Error('useGroup needs <GroupProvider>');
  return v;
}
