import type { ReactNode } from 'react';
import { Box, Typography } from '@mui/material';
import { colors } from '../theme';

interface Props {
  title: string;
  children?: ReactNode;
}

/**
 * Hero / page-title banner: a background photograph under a semi-transparent deep-navy tint
 * (rgba(27, 49, 104, 0.85)), with a bold white heading and a short white accent bar.
 * Replace public/hero.png with a real photograph and the same tint is applied to it.
 */
export function HeroBanner({ title, children }: Props) {
  return (
    <Box
      data-testid="hero-banner"
      sx={{
        backgroundColor: colors.navy,
        backgroundImage: `linear-gradient(${colors.heroTint}, ${colors.heroTint}), url(/hero.png)`,
        backgroundSize: 'cover',
        backgroundPosition: 'center',
        color: colors.white,
        borderRadius: 1,
        px: { xs: 3, md: 5 },
        py: { xs: 3, md: 4 },
      }}
    >
      <Typography variant="h4" component="h1" sx={{ color: colors.white, fontWeight: 800 }}>
        {title}
      </Typography>
      <Box
        data-testid="hero-accent"
        sx={{ width: 56, height: 4, backgroundColor: colors.white, borderRadius: 2, mt: 1.5 }}
      />
      {children && <Box sx={{ mt: 2, color: colors.white }}>{children}</Box>}
    </Box>
  );
}
