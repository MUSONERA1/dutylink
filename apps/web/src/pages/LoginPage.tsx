import { Box, Card, CardContent, Container, Stack, Typography } from '@mui/material';
import QrCode2Icon from '@mui/icons-material/QrCode2';
import PhoneIphoneIcon from '@mui/icons-material/PhoneIphone';
import { useTranslation } from 'react-i18next';

/** Placeholder: QR login (like WhatsApp Web) and phone + OTP arrive in the web dashboard phase. */
export function LoginPage() {
  const { t } = useTranslation();
  return (
    <Container maxWidth="sm" sx={{ py: 6 }}>
      <Stack spacing={3}>
        <Typography variant="h4" component="h1" color="primary">
          {t('login.title')}
        </Typography>
        <Card variant="outlined">
          <CardContent>
            <Stack direction="row" spacing={2}>
              <QrCode2Icon color="secondary" fontSize="large" />
              <Box>
                <Typography variant="h6">{t('login.qrTitle')}</Typography>
                <Typography color="text.secondary">{t('login.qrBody')}</Typography>
              </Box>
            </Stack>
          </CardContent>
        </Card>
        <Card variant="outlined">
          <CardContent>
            <Stack direction="row" spacing={2}>
              <PhoneIphoneIcon color="secondary" fontSize="large" />
              <Box>
                <Typography variant="h6">{t('login.phoneTitle')}</Typography>
                <Typography color="text.secondary">{t('login.phoneBody')}</Typography>
              </Box>
            </Stack>
          </CardContent>
        </Card>
      </Stack>
    </Container>
  );
}
