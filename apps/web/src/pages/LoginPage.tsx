import { useState, type FormEvent } from 'react';
import { Navigate } from 'react-router-dom';
import {
  Alert,
  Button,
  Card,
  CardContent,
  Container,
  Stack,
  Tab,
  Tabs,
  TextField,
  Typography,
} from '@mui/material';
import { useTranslation } from 'react-i18next';
import { useAuth } from '../auth/AuthProvider';

/** Phone + SMS code (the real way) and e-mail + password (for the development test users). */
export function LoginPage() {
  const { t } = useTranslation();
  const auth = useAuth();
  const [tab, setTab] = useState<'phone' | 'email'>('phone');
  const [phone, setPhone] = useState('');
  const [code, setCode] = useState('');
  const [codeSent, setCodeSent] = useState(false);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  if (auth.session) return <Navigate to="/scheduling" replace />;

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
    } catch (e) {
      setError(e instanceof Error ? e.message : t('login.failed'));
    } finally {
      setBusy(false);
    }
  }

  function submit(e: FormEvent) {
    e.preventDefault();
    if (tab === 'email') return void run(() => auth.signInWithPassword(email.trim(), password));
    if (!codeSent) {
      return void run(async () => {
        await auth.sendOtp(phone.trim());
        setCodeSent(true);
      });
    }
    return void run(() => auth.verifyOtp(phone.trim(), code.trim()));
  }

  return (
    <Container maxWidth="sm" sx={{ py: 6 }}>
      <Stack spacing={3} component="form" onSubmit={submit}>
        <Typography variant="h4" component="h1" color="primary">
          {t('login.title')}
        </Typography>
        <Card variant="outlined">
          <CardContent>
            <Tabs value={tab} onChange={(_, v) => setTab(v)} sx={{ mb: 2 }}>
              <Tab value="phone" label={t('login.phoneTab')} />
              <Tab value="email" label={t('login.emailTab')} />
            </Tabs>
            <Stack spacing={2}>
              {tab === 'phone' ? (
                <>
                  <TextField
                    label={t('login.phone')}
                    placeholder="+250788000000"
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    disabled={codeSent}
                    required
                  />
                  {codeSent && (
                    <TextField
                      label={t('login.code')}
                      value={code}
                      onChange={(e) => setCode(e.target.value)}
                      slotProps={{ htmlInput: { inputMode: 'numeric', maxLength: 6 } }}
                      required
                    />
                  )}
                </>
              ) : (
                <>
                  <TextField
                    label={t('login.email')}
                    type="email"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    required
                  />
                  <TextField
                    label={t('login.password')}
                    type="password"
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    required
                  />
                </>
              )}
              {error && <Alert severity="error">{error}</Alert>}
              <Button type="submit" variant="contained" disabled={busy}>
                {tab === 'phone' && !codeSent ? t('login.sendCode') : t('login.signIn')}
              </Button>
            </Stack>
          </CardContent>
        </Card>
        <Typography color="text.secondary">{t('login.qrBody')}</Typography>
      </Stack>
    </Container>
  );
}
