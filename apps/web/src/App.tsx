import { Navigate, Route, Routes } from 'react-router-dom';
import { CircularProgress, Container, Typography } from '@mui/material';
import { useTranslation } from 'react-i18next';
import { AppLayout } from './layout/AppLayout';
import { LoginPage } from './pages/LoginPage';
import { CommunityPage } from './pages/CommunityPage';
import { GroupPage } from './pages/GroupPage';
import { SchedulingPage } from './pages/SchedulingPage';
import { ScheduleBoardPage } from './pages/ScheduleBoardPage';
import { TasksPage } from './pages/TasksPage';
import { ReportsPage } from './pages/ReportsPage';
import { AuthProvider, useAuth } from './auth/AuthProvider';
import { GroupProvider } from './auth/GroupContext';
import { isConfigured } from './supabase';

/** Everything except the sign-in page needs a session. */
function Protected() {
  const { session, ready } = useAuth();
  if (!ready) {
    return (
      <Container sx={{ py: 6, textAlign: 'center' }}>
        <CircularProgress aria-label="Loading" />
      </Container>
    );
  }
  if (!session) return <Navigate to="/login" replace />;
  return (
    <GroupProvider>
      <AppLayout />
    </GroupProvider>
  );
}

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
    <AuthProvider>
      <Routes>
        <Route path="/login" element={<LoginPage />} />
        <Route element={<Protected />}>
          <Route path="/" element={<Navigate to="/scheduling" replace />} />
          <Route path="/community" element={<CommunityPage />} />
          <Route path="/group" element={<GroupPage />} />
          <Route path="/scheduling" element={<SchedulingPage />} />
          <Route path="/scheduling/:id" element={<ScheduleBoardPage />} />
          <Route path="/tasks" element={<TasksPage />} />
          <Route path="/joint" element={<SchedulingPage joint />} />
          <Route path="/reports" element={<ReportsPage />} />
        </Route>
      </Routes>
    </AuthProvider>
  );
}
