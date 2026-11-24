import { Navigate, Route, Routes } from 'react-router-dom';
import { Container, Typography } from '@mui/material';
import { useTranslation } from 'react-i18next';
import { AppLayout, menuItems } from './layout/AppLayout';
import { LoginPage } from './pages/LoginPage';
import { SectionPage } from './pages/SectionPage';
import { isConfigured } from './supabase';

export function App() {
  const { t } = useTranslation();

  if (!isConfigured) {
    return (
      <Container maxWidth="sm" sx={{ py: 6 }}>
        <Typography variant="h5" component="h1" gutterBottom>
          {t('notConfigured.title')}
        </Typography>
        <Typography>{t('notConfigured.body')}</Typography>
      </Container>
    );
  }

  return (
    <Routes>
      <Route element={<AppLayout />}>
        <Route path="/" element={<Navigate to="/scheduling" replace />} />
        {menuItems.map((item) => (
          <Route key={item.id} path={`/${item.id}`} element={<SectionPage id={item.id} />} />
        ))}
        <Route path="/login" element={<LoginPage />} />
      </Route>
    </Routes>
  );
}
