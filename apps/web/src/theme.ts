import { createTheme } from '@mui/material/styles';

/** Brand colours from the guide: navy primary, teal accent. */
export function buildTheme(mode: 'light' | 'dark') {
  const dark = mode === 'dark';
  return createTheme({
    palette: {
      mode,
      primary: { main: dark ? '#A9C8EA' : '#16324F' },
      secondary: { main: dark ? '#5FD4B8' : '#0B7A64' },
    },
    shape: { borderRadius: 8 },
  });
}
