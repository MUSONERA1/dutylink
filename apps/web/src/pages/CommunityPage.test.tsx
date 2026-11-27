import { render, screen } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { describe, expect, it, vi } from 'vitest';
import { CommunityOverviewCard } from './CommunityPage';

vi.mock('../api/rpc', () => ({
  rpc: vi.fn(async () => ({
    groups: [
      {
        id: 'g1',
        name: 'Station A',
        admin_name: 'Bob',
        members: 8,
        required: 10,
        filled: 7,
        open_places: 3,
        away: 2,
        needs_replacement: 0,
        schedules_today: 1,
      },
      {
        id: 'g2',
        name: 'Station B',
        admin_name: 'Carol',
        members: 5,
        required: 0,
        filled: 0,
        open_places: 0,
        away: 0,
        needs_replacement: 0,
        schedules_today: 0,
      },
    ],
    totals: {
      groups: 2,
      members: 13,
      required: 10,
      filled: 7,
      open_places: 3,
      away: 2,
      needs_replacement: 0,
    },
  })),
  friendlyError: (e: unknown) => String(e),
}));

describe('community overview', () => {
  it('shows the coverage of today, the open places and who is away', async () => {
    render(
      <QueryClientProvider client={new QueryClient()}>
        <CommunityOverviewCard communityId="c1" />
      </QueryClientProvider>,
    );
    expect(await screen.findByTestId('overview-total')).toHaveTextContent('7 / 10');
    expect(screen.getByText('Open places: 3')).toBeInTheDocument();
    expect(screen.getByText('People away: 2')).toBeInTheDocument();
    expect(screen.getByTestId('overview-group-Station A')).toBeInTheDocument();
    expect(screen.getByText('No schedule today')).toBeInTheDocument();
  });
});
