import { describe, expect, it } from 'vitest';
import { render, screen } from '@testing-library/react';
import { ThemeProvider } from '@mui/material';
import { buildTheme, colors } from './theme';
import { HeroBanner } from './components/HeroBanner';

const theme = buildTheme();

describe('colours from the style brief', () => {
  it('uses the exact navy, white, slate, off-white and border values', () => {
    expect(colors.navy).toBe('#1B3168');
    expect(colors.navyHover).toBe('#13234D');
    expect(colors.white).toBe('#FFFFFF');
    expect(colors.text).toBe('#333333');
    expect(colors.surfaceSoft).toBe('#F4F6F9');
    expect(colors.borderSoft).toBe('#DEE2E6');
    expect(colors.navBorder).toBe('#E5E7EB');
    expect(colors.heroTint).toBe('rgba(27, 49, 104, 0.85)');
  });
});

describe('surfaces', () => {
  it('main canvas is pure white with dark slate text', () => {
    expect(theme.palette.background.default).toBe('#FFFFFF');
    expect(theme.palette.background.paper).toBe('#FFFFFF');
    expect(theme.palette.text.primary).toBe('#333333');
  });

  it('header is solid navy with white text', () => {
    const root = theme.components?.MuiAppBar?.styleOverrides?.root as Record<string, string>;
    expect(root.backgroundColor).toBe('#1B3168');
    expect(root.color).toBe('#FFFFFF');
  });

  it('navigation is white with a 1px light border and navy links', () => {
    const paper = theme.components?.MuiDrawer?.styleOverrides?.paper as Record<string, string>;
    expect(paper.backgroundColor).toBe('#FFFFFF');
    expect(paper.borderRight).toBe('1px solid #E5E7EB');
    expect(paper.color).toBe('#1B3168');
  });

  it('cards are soft off-white with a thin light-grey border', () => {
    const root = theme.components?.MuiCard?.styleOverrides?.root as Record<string, string>;
    expect(root.backgroundColor).toBe('#F4F6F9');
    expect(root.border).toBe('1px solid #DEE2E6');
  });

  it('primary buttons and accordion bars are navy, darker on hover', () => {
    const button = theme.components?.MuiButton?.styleOverrides?.contained as Record<
      string,
      unknown
    >;
    expect(button.backgroundColor).toBe('#1B3168');
    expect(button['&:hover']).toEqual({ backgroundColor: '#13234D' });

    const accordion = theme.components?.MuiAccordionSummary?.styleOverrides?.root as Record<
      string,
      unknown
    >;
    expect(accordion.backgroundColor).toBe('#1B3168');
    expect(accordion.color).toBe('#FFFFFF');
    expect(accordion['&:hover']).toEqual({ backgroundColor: '#13234D' });
  });
});

describe('<HeroBanner />', () => {
  it('shows a bold white heading and a white accent bar on the navy-tinted photograph', () => {
    render(
      <ThemeProvider theme={theme}>
        <HeroBanner title="Scheduling">Plan duties here.</HeroBanner>
      </ThemeProvider>,
    );
    const heading = screen.getByRole('heading', { name: 'Scheduling' });
    expect(heading).toHaveStyle({ color: 'rgb(255, 255, 255)', fontWeight: '800' });
    expect(screen.getByTestId('hero-accent')).toHaveStyle({
      backgroundColor: 'rgb(255, 255, 255)',
    });
    expect(screen.getByText('Plan duties here.')).toBeInTheDocument();
  });

  it('layers the 85% navy tint over the photograph', () => {
    render(
      <ThemeProvider theme={theme}>
        <HeroBanner title="Tasks" />
      </ThemeProvider>,
    );
    const banner = screen.getByTestId('hero-banner');
    const css = getComputedStyle(banner);
    expect(css.backgroundImage).toContain('rgba(27, 49, 104, 0.85)');
    expect(css.backgroundImage).toContain('/hero.png');
  });
});
