import { Stack, Typography } from '@mui/material';
import { useTranslation } from 'react-i18next';
import { ApiStatus } from '../ApiStatus';

interface Props {
  /** i18n key suffix: menu.<id> for the title, pages.<id> for the description. */
  id: string;
}

export function SectionPage({ id }: Props) {
  const { t } = useTranslation();
  return (
    <Stack spacing={2}>
      <Typography variant="h4" component="h1">
        {t(`menu.${id}`)}
      </Typography>
      <Typography color="text.secondary">{t(`pages.${id}`)}</Typography>
      <ApiStatus />
    </Stack>
  );
}
