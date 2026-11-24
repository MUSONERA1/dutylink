import { beforeEach, describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { ThemeProvider } from '@mui/material';
import { App } from './App';
import { buildTheme } from './theme';
import { checkHealth } from './health';

const config = vi.hoisted(() => ({ isConfigured: true }));

vi.mock('./supabase', () => ({
  get isConfigured() {
    return config.isConfigured;
  },
  getSupabase: vi.fn(),
}));
vi.mock('./health', () => ({ checkHealth: vi.fn() }));

function renderAt(path: string) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  render(
    <QueryClientProvider client={client}>
      <MemoryRouter initialEntries={[path]}>
        <ThemeProvider theme={buildTheme('light')}>
          <App />
        </ThemeProvider>
      </MemoryRouter>
    </QueryClientProvider>,
  );
}

describe('<App />', () => {
  beforeEach(() => {
    config.isConfigured = true;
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
    vi.mocked(checkHealth).mockResolvedValue({
      status: 'ok',
      service: 's',
      version: '1',
      time: new Date().toISOString(),
    });
  });

  it('shows the side menu with every section from the guide', () => {
    renderAt('/scheduling');
    const nav = screen.getByRole('navigation', { name: 'Main' });
    for (const label of ['Community', 'Group', 'Scheduling', 'Tasks', 'Joint duties', 'Reports']) {
      expect(nav).toHaveTextContent(label);
    }
  });

  it('redirects the root path to Scheduling', async () => {
    renderAt('/');
    expect(await screen.findByRole('heading', { name: 'Scheduling' })).toBeInTheDocument();
  });

  it('shows each section page and the API status', async () => {
    renderAt('/tasks');
    expect(await screen.findByRole('heading', { name: 'Tasks' })).toBeInTheDocument();
    expect(await screen.findByText('API connected')).toBeInTheDocument();
  });

  it('shows the sign-in placeholder with QR and phone options', () => {
    renderAt('/login');
    expect(screen.getByRole('heading', { name: 'Sign in to DutyLink' })).toBeInTheDocument();
    expect(screen.getByText('Scan with your phone')).toBeInTheDocument();
  });

  it('explains what to do when Supabase is not configured', () => {
    config.isConfigured = false;
    renderAt('/');
    expect(screen.getByRole('heading', { name: 'Supabase is not configured' })).toBeInTheDocument();
  });
});
