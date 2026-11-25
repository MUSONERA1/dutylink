import { beforeEach, describe, expect, it, vi } from 'vitest';
import { fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { ThemeProvider } from '@mui/material';
import { App } from './App';
import { buildTheme } from './theme';

const state = vi.hoisted(() => ({
  isConfigured: true,
  session: null as null | object,
  signInWithPassword: vi.fn(),
  rpc: vi.fn(),
}));

vi.mock('./supabase', () => ({
  get isConfigured() {
    return state.isConfigured;
  },
  getSupabase: vi.fn(),
}));
vi.mock('./auth/AuthProvider', () => ({
  AuthProvider: ({ children }: { children: React.ReactNode }) => children,
  useAuth: () => ({
    session: state.session,
    ready: true,
    signInWithPassword: state.signInWithPassword,
    sendOtp: vi.fn(),
    verifyOtp: vi.fn(),
    signOut: vi.fn(),
  }),
}));
vi.mock('./api/rpc', async (orig) => ({
  ...(await orig<typeof import('./api/rpc')>()),
  rpc: (name: string, params?: unknown) => state.rpc(name, params),
}));

function renderAt(path: string) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  render(
    <QueryClientProvider client={client}>
      <MemoryRouter initialEntries={[path]}>
        <ThemeProvider theme={buildTheme()}>
          <App />
        </ThemeProvider>
      </MemoryRouter>
    </QueryClientProvider>,
  );
}

const group = {
  id: 'g1',
  name: 'Kigali Station',
  description: null,
  timezone: 'Africa/Kigali',
  is_admin: true,
  member_count: 3,
  community_id: null,
  community_name: null,
};

describe('<App />', () => {
  beforeEach(() => {
    state.isConfigured = true;
    state.session = { user: { id: 'u1' } };
    state.signInWithPassword.mockReset();
    state.rpc.mockReset();
    state.rpc.mockImplementation(async (name: string) => {
      if (name === 'list_my_groups') return [group];
      if (name === 'list_schedules')
        return [
          {
            id: 's1',
            name: 'Week 49',
            status: 'DRAFT',
            period_type: 'WEEKLY',
            start_date: '2026-12-01',
            end_date: '2026-12-07',
            duty_names: ['Security'],
            slot_count: 14,
            filled_count: 10,
            kind: 'GROUP',
            locked_by_name: null,
          },
        ];
      return [];
    });
    // Wide screen: the permanent side menu is shown.
    window.matchMedia = ((query: string) => ({
      matches: true,
      media: query,
      addEventListener: () => undefined,
      removeEventListener: () => undefined,
      addListener: () => undefined,
      removeListener: () => undefined,
      onchange: null,
      dispatchEvent: () => false,
    })) as unknown as typeof window.matchMedia;
  });

  it('shows the side menu with every section from the guide', async () => {
    renderAt('/scheduling');
    const nav = await screen.findByRole('navigation', { name: 'Main' });
    for (const label of ['Community', 'Group', 'Scheduling', 'Tasks', 'Joint duties', 'Reports']) {
      expect(nav).toHaveTextContent(label);
    }
  });

  it('redirects the root path to Scheduling and lists the schedules of the group', async () => {
    renderAt('/');
    expect(await screen.findByRole('heading', { name: 'Scheduling' })).toBeInTheDocument();
    expect(await screen.findByText('Week 49')).toBeInTheDocument();
    expect(screen.getByText(/10\/14/)).toBeInTheDocument();
  });

  it('sends people without a session to the sign-in page', async () => {
    state.session = null;
    renderAt('/tasks');
    expect(await screen.findByRole('heading', { name: 'Sign in to DutyLink' })).toBeInTheDocument();
  });

  it('signs in with e-mail and password and shows a refusal', async () => {
    state.session = null;
    state.signInWithPassword.mockRejectedValue(new Error('Invalid login credentials'));
    renderAt('/login');
    fireEvent.click(screen.getByRole('tab', { name: 'E-mail' }));
    fireEvent.change(screen.getByLabelText(/E-mail/, { selector: 'input' }), {
      target: { value: 'a@b.co' },
    });
    fireEvent.change(screen.getByLabelText(/Password/), { target: { value: 'secret' } });
    fireEvent.click(screen.getByRole('button', { name: 'Sign in' }));
    await screen.findByText('Invalid login credentials');
    expect(state.signInWithPassword).toHaveBeenCalledWith('a@b.co', 'secret');
    expect(await screen.findByText('Invalid login credentials')).toBeInTheDocument();
  });

  it('hides statistics from people without the responsibility', async () => {
    state.rpc.mockImplementation(async (name: string) => {
      if (name === 'list_my_groups') return [{ ...group, is_admin: false }];
      return [];
    });
    renderAt('/reports');
    expect(await screen.findByText(/only for leaders/)).toBeInTheDocument();
  });

  it('explains what to do when Supabase is not configured', () => {
    state.isConfigured = false;
    renderAt('/');
    expect(screen.getByRole('heading', { name: 'Supabase is not configured' })).toBeInTheDocument();
  });
});
