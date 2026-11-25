import { useState, type ReactNode } from 'react';
import { NavLink, Outlet } from 'react-router-dom';
import {
  AppBar,
  MenuItem,
  Select,
  Box,
  Drawer,
  IconButton,
  List,
  ListItemButton,
  ListItemIcon,
  ListItemText,
  Toolbar,
  Typography,
  useMediaQuery,
  useTheme,
} from '@mui/material';
import MenuIcon from '@mui/icons-material/Menu';
import ApartmentIcon from '@mui/icons-material/Apartment';
import GroupsIcon from '@mui/icons-material/Groups';
import EventNoteIcon from '@mui/icons-material/EventNote';
import TaskAltIcon from '@mui/icons-material/TaskAlt';
import HandshakeIcon from '@mui/icons-material/Handshake';
import BarChartIcon from '@mui/icons-material/BarChart';
import LogoutIcon from '@mui/icons-material/Logout';
import { useTranslation } from 'react-i18next';
import { colors } from '../theme';
import { useAuth } from '../auth/AuthProvider';
import { LANGUAGES, chooseLanguage } from '../i18n';
import { useGroup } from '../auth/GroupContext';

const DRAWER_WIDTH = 232;

export const menuItems: { id: string; icon: ReactNode }[] = [
  { id: 'community', icon: <ApartmentIcon /> },
  { id: 'group', icon: <GroupsIcon /> },
  { id: 'scheduling', icon: <EventNoteIcon /> },
  { id: 'tasks', icon: <TaskAltIcon /> },
  { id: 'joint', icon: <HandshakeIcon /> },
  { id: 'reports', icon: <BarChartIcon /> },
];

export function AppLayout() {
  const { t, i18n } = useTranslation();
  const theme = useTheme();
  const wide = useMediaQuery(theme.breakpoints.up('md'));
  const [open, setOpen] = useState(false);
  const { signOut } = useAuth();
  const { groups, group, select } = useGroup();

  const menu = (
    <Box role="navigation" aria-label="Main">
      <Toolbar sx={{ backgroundColor: colors.navy, color: colors.white }}>
        <Typography variant="h6" sx={{ fontWeight: 700, color: colors.white }}>
          {t('app.name')}
        </Typography>
      </Toolbar>
      {groups.length > 0 && (
        <Box sx={{ p: 2 }}>
          <Select
            size="small"
            fullWidth
            value={group?.id ?? ''}
            onChange={(e) => select(e.target.value)}
            inputProps={{ 'aria-label': t('menu.group') }}
          >
            {groups.map((g) => (
              <MenuItem key={g.id} value={g.id}>
                {g.name}
              </MenuItem>
            ))}
          </Select>
        </Box>
      )}
      <Box sx={{ px: 2, pb: 1 }}>
        <Select
          size="small"
          fullWidth
          value={i18n.language}
          onChange={(e) => chooseLanguage(e.target.value)}
          inputProps={{ 'aria-label': 'Language' }}
        >
          {LANGUAGES.map((l) => (
            <MenuItem key={l.code} value={l.code}>
              {l.label}
            </MenuItem>
          ))}
        </Select>
      </Box>
      <List>
        {menuItems.map((item) => (
          <ListItemButton
            key={item.id}
            component={NavLink}
            to={`/${item.id}`}
            onClick={() => setOpen(false)}
          >
            <ListItemIcon>{item.icon}</ListItemIcon>
            <ListItemText primary={t(`menu.${item.id}`)} />
          </ListItemButton>
        ))}
        <ListItemButton onClick={() => void signOut()}>
          <ListItemIcon>
            <LogoutIcon />
          </ListItemIcon>
          <ListItemText primary={t('menu.signOut')} />
        </ListItemButton>
      </List>
    </Box>
  );

  return (
    <Box sx={{ display: 'flex', minHeight: '100vh' }}>
      {!wide && (
        <AppBar position="fixed">
          <Toolbar>
            <IconButton
              color="inherit"
              edge="start"
              aria-label="Menu"
              onClick={() => setOpen(true)}
            >
              <MenuIcon />
            </IconButton>
            <Typography variant="h6" sx={{ ml: 1 }}>
              {t('app.name')}
            </Typography>
          </Toolbar>
        </AppBar>
      )}
      <Drawer
        variant={wide ? 'permanent' : 'temporary'}
        open={wide || open}
        onClose={() => setOpen(false)}
        sx={{ width: wide ? DRAWER_WIDTH : 0, '& .MuiDrawer-paper': { width: DRAWER_WIDTH } }}
      >
        {menu}
      </Drawer>
      <Box component="main" sx={{ flex: 1, p: 3, pt: wide ? 3 : 10, minWidth: 0 }}>
        <Outlet />
      </Box>
    </Box>
  );
}
