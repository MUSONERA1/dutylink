import { Stack, Typography } from '@mui/material';
import { useTranslation } from 'react-i18next';
import { ApiStatus } from '../ApiStatus';
import { HeroBanner } from '../components/HeroBanner';

interface Props {
  /** i18n key suffix: menu.<id> for the title, pages.<id> for the description. */
  id: string;
}

export function SectionPage({ id }: Props) {
  const { t } = useTranslation();
  return (
    <Stack spacing={3}>
      <HeroBanner title={t(`menu.${id}`)}>
        <Typography sx={{ color: 'inherit' }}>{t(`pages.${id}`)}</Typography>
      </HeroBanner>
      <ApiStatus />
    </Stack>
  );
}
