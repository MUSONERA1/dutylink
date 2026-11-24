import { describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { ApiStatus } from './ApiStatus';
import { checkHealth } from './health';

vi.mock('./health', () => ({ checkHealth: vi.fn() }));

function renderStatus() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  render(
    <QueryClientProvider client={client}>
      <ApiStatus />
    </QueryClientProvider>,
  );
}

describe('<ApiStatus />', () => {
  it('shows "API connected" when health succeeds', async () => {
    vi.mocked(checkHealth).mockResolvedValue({
      status: 'ok',
      service: 's',
      version: '1',
      time: new Date().toISOString(),
    });
    renderStatus();
    expect(await screen.findByText(/API connected/)).toBeInTheDocument();
  });

  it('shows "API unreachable" and the reason when health fails', async () => {
    vi.mocked(checkHealth).mockRejectedValue(new Error('offline'));
    renderStatus();
    expect(await screen.findByText(/API unreachable/)).toBeInTheDocument();
    expect(screen.getByText('offline')).toBeInTheDocument();
  });
});
