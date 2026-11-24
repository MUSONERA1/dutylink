import { createTheme } from '@mui/material/styles';

/**
 * Surface and background colours (owner brief, Nov 2026): deep institutional navy for headers
 * and action blocks, a pure white canvas, and a soft cool off-white only for secondary surfaces.
 */
export const colors = {
  navy: '#1B3168',
  navyHover: '#13234D',
  white: '#FFFFFF',
  text: '#333333',
  surfaceSoft: '#F4F6F9',
  borderSoft: '#DEE2E6',
  navBorder: '#E5E7EB',
  /** Navy tint over hero photographs: rgba(27, 49, 104, 0.85). */
  heroTint: 'rgba(27, 49, 104, 0.85)',
  teal: '#0B7A64',
} as const;

/** One light theme: white canvas, navy headers and primary action blocks. */
export function buildTheme() {
  return createTheme({
    palette: {
      mode: 'light',
      primary: { main: colors.navy, dark: colors.navyHover, contrastText: colors.white },
      secondary: { main: colors.teal },
      background: { default: colors.white, paper: colors.white },
      text: { primary: colors.text },
      divider: colors.navBorder,
    },
    shape: { borderRadius: 8 },
    components: {
      // Main header: solid navy, white text.
      MuiAppBar: {
        styleOverrides: {
          root: { backgroundColor: colors.navy, color: colors.white, boxShadow: 'none' },
        },
      },
      // Primary navigation: white with a 1px light border, navy links.
      MuiDrawer: {
        styleOverrides: {
          paper: {
            backgroundColor: colors.white,
            color: colors.navy,
            borderRight: `1px solid ${colors.navBorder}`,
          },
        },
      },
      MuiListItemButton: {
        styleOverrides: {
          root: {
            color: colors.navy,
            '&.active, &.Mui-selected': { backgroundColor: colors.surfaceSoft, fontWeight: 700 },
            '&:hover': { backgroundColor: colors.surfaceSoft },
          },
        },
      },
      MuiListItemIcon: { styleOverrides: { root: { color: colors.navy } } },
      // Primary action blocks: solid navy, white text, darker on hover.
      MuiButton: {
        styleOverrides: {
          contained: {
            backgroundColor: colors.navy,
            color: colors.white,
            transition: 'background-color 150ms ease',
            '&:hover': { backgroundColor: colors.navyHover },
          },
          outlined: { color: colors.navy, borderColor: colors.navy },
        },
      },
      // Expandable rows / category bars: navy with white text.
      MuiAccordionSummary: {
        styleOverrides: {
          root: {
            backgroundColor: colors.navy,
            color: colors.white,
            transition: 'background-color 150ms ease',
            '&:hover': { backgroundColor: colors.navyHover },
          },
          expandIconWrapper: { color: colors.white },
        },
      },
      // Secondary surfaces: soft off-white with a thin light-grey border.
      MuiCard: {
        styleOverrides: {
          root: {
            backgroundColor: colors.surfaceSoft,
            border: `1px solid ${colors.borderSoft}`,
            boxShadow: 'none',
          },
        },
      },
      MuiPaper: { styleOverrides: { outlined: { borderColor: colors.borderSoft } } },
    },
  });
}
