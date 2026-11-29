import React, { useCallback, useEffect, useRef, useState } from 'react';
import { ActivityIndicator, StyleSheet, Switch, Text, View } from 'react-native';
import { AlertCircle, Lock, Phone, RefreshCw, Save, Trash2 } from 'lucide-react-native';
import { OasisPressable as Pressable, OasisTextInput as TextInput } from '@/components/oasis/OasisPrimitives';
import { useTheme } from '@/context/ThemeContext';
import { CONTACT_PHONE_ERROR, normalizeContactPhone } from '@/lib/contactPhone';
import { loadProfileContact, saveProfileContact, type ProfileContact } from '@/lib/profileContact';

type Props = { userId: string; restricted: boolean; onSaved: (message: string) => void };

export function ProfileContactSettings({ userId, restricted, onSaved }: Props) {
  const { colors } = useTheme();
  const [phone, setPhone] = useState('');
  const [visible, setVisible] = useState(false);
  const [saved, setSaved] = useState<ProfileContact | null>(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [loaded, setLoaded] = useState(false);
  const [error, setError] = useState('');
  const sequence = useRef(0);
  const writePending = useRef(false);

  const load = useCallback(async () => {
    const request = ++sequence.current;
    setLoading(true); setLoaded(false); setError('');
    try {
      const contact = await loadProfileContact(userId);
      if (request !== sequence.current) return;
      setSaved(contact); setPhone(contact?.phone || ''); setVisible(contact?.is_visible || false); setLoaded(true);
    } catch {
      if (request === sequence.current) setError('تعذر تحميل رقم التواصل. أعد المحاولة.');
    } finally { if (request === sequence.current) setLoading(false); }
  }, [userId]);

  useEffect(() => { void load(); return () => { sequence.current++; }; }, [load]);
  const normalized = normalizeContactPhone(phone);
  const validation = normalized === null ? CONTACT_PHONE_ERROR : '';
  const dirty = normalized !== (saved?.phone || '') || visible !== (saved?.is_visible || false);
  const busy = loading || saving || !loaded;

  async function save(remove = false) {
    if (busy || writePending.current || (!remove && validation)) return;
    writePending.current = true;
    const request = ++sequence.current;
    setSaving(true); setError('');
    try {
      const contact = await saveProfileContact(userId, remove ? '' : phone, remove ? false : visible);
      if (request !== sequence.current) return;
      setSaved(contact); setPhone(contact?.phone || ''); setVisible(contact?.is_visible || false);
      onSaved(!contact ? 'تم حذف رقم التواصل.' : contact.is_visible && !restricted ? 'رقم التواصل ظاهر في ملفك العام.' : 'رقم التواصل محفوظ ومخفي عن الآخرين.');
    } catch {
      if (request === sequence.current) setError('تعذر حفظ رقم التواصل. لم يتم تأكيد التغيير؛ أعد المحاولة.');
    } finally {
      writePending.current = false;
      if (request === sequence.current) setSaving(false);
    }
  }

  return <View testID="profile-contact-settings" style={[styles.card, { borderColor: colors.line }]}>
    <View style={styles.row}><Phone size={20} color={colors.primary} /><Text style={[styles.title, { color: colors.ink }]}>رقم التواصل الاختياري</Text></View>
    <Text style={[styles.hint, { color: colors.muted }]}>أضف رقمًا ليتمكن الآخرون من الاتصال بك. الرقم اختياري ومخفي افتراضيًا، ولا يغيّر بيانات تسجيل الدخول.</Text>
    {loading ? (
      <View testID="profile-contact-settings-skeleton" accessibilityRole="progressbar" accessibilityLabel="تحميل إعدادات التواصل" accessibilityLiveRegion="polite" style={styles.loadingState}>
        <View style={styles.skeletonHeader}>
          <View style={[styles.skeletonIcon, { backgroundColor: colors.line }]} />
          <View style={styles.skeletonHeading}>
            <View style={[styles.skeletonLine, { width: '48%', backgroundColor: colors.line }]} />
            <View style={[styles.skeletonLine, { width: '76%', backgroundColor: colors.line }]} />
          </View>
        </View>
        <View style={styles.skeletonCopy}>
          <View style={[styles.skeletonLine, { width: '92%', backgroundColor: colors.line }]} />
          <View style={[styles.skeletonLine, { width: '68%', backgroundColor: colors.line }]} />
        </View>
        <View style={[styles.skeletonInput, { backgroundColor: colors.background, borderColor: colors.line }]} />
        <View style={styles.skeletonPrivacy}>
          <View style={styles.skeletonHeading}>
            <View style={[styles.skeletonLine, { width: 112, backgroundColor: colors.line }]} />
            <View style={[styles.skeletonLine, { width: 154, backgroundColor: colors.line }]} />
          </View>
          <View style={[styles.skeletonSwitch, { backgroundColor: colors.line }]}>
            <View style={[styles.skeletonSwitchThumb, { backgroundColor: colors.surface }]} />
          </View>
        </View>
        <View style={styles.skeletonActions}>
          <View style={[styles.skeletonAction, { backgroundColor: colors.line }]} />
          <View style={[styles.skeletonActionSecondary, { backgroundColor: colors.background, borderColor: colors.line }]} />
        </View>
      </View>
    ) : !loaded ? (
      <View testID="profile-contact-settings-error" accessibilityLiveRegion="polite" style={styles.recovery}>
        <View style={[styles.recoveryIcon, { backgroundColor: colors.soft }]}><AlertCircle size={21} color={colors.danger} /></View>
        <Text accessibilityRole="header" style={[styles.recoveryTitle, { color: colors.ink }]}>تعذر تحميل إعدادات التواصل</Text>
        <Text style={[styles.hint, { color: colors.muted }]}>{error || 'تحقق من اتصالك ثم أعد المحاولة.'}</Text>
        <Pressable accessibilityRole="button" accessibilityLabel="إعادة تحميل إعدادات التواصل" onPress={() => void load()} style={[styles.retryButton, { backgroundColor: colors.surface, borderColor: colors.line }]}>
          <RefreshCw size={16} color={colors.primary} />
          <Text style={{ color: colors.primary, fontWeight: '700' }}>إعادة المحاولة</Text>
        </Pressable>
      </View>
    ) : (
      <>
        <TextInput accessibilityLabel="رقم التواصل" value={phone} onChangeText={value => { setPhone(value); setError(''); if (!value.trim()) setVisible(false); }} keyboardType="phone-pad" autoComplete="tel" autoCorrect={false} autoCapitalize="none" maxLength={30} editable={!busy} placeholder="05xxxxxxxx أو +9665xxxxxxxx" placeholderTextColor={colors.muted} style={[styles.input, { color: colors.ink, backgroundColor: colors.background, borderColor: validation ? colors.danger : colors.line }]} />
        {!!validation && <Text accessibilityRole="alert" style={[styles.hint, { color: colors.danger }]}>{validation}</Text>}
        <View style={styles.row}>
          <View style={{ flex: 1, gap: 4 }}><Text style={[styles.label, { color: colors.ink }]}>إظهار رقم التواصل</Text><Text style={[styles.hint, { color: colors.muted }]}>يظهر في ملفك العام بعد الحفظ.</Text></View>
          <Switch accessibilityLabel="إظهار رقم التواصل" disabled={busy || !normalized} value={visible} onValueChange={value => { setVisible(value); setError(''); }} trackColor={{ false: colors.line, true: '#A7F3D0' }} thumbColor={visible ? colors.primary : colors.muted} />
        </View>
        <View style={styles.row}><Lock size={15} color={colors.muted} /><Text style={[styles.hint, { flex: 1, color: colors.muted }]}>{restricted ? 'حسابك خاص أو اسمك مخفي؛ سيبقى الرقم مخفيًا عن الآخرين حتى يصبح ملفك عامًا.' : 'إيقاف الإظهار يمنع الآخرين من قراءة الرقم، ويظل متاحًا لك في إعداداتك.'}</Text></View>
        {!!error && <Text accessibilityRole="alert" style={[styles.hint, { color: colors.danger }]}>{error}</Text>}
        <View style={styles.row}>
          <Pressable accessibilityLabel="حفظ رقم التواصل" onPress={() => void save()} disabled={busy || !dirty || !!validation} style={[styles.button, { flex: 1, backgroundColor: colors.primary }]}>{saving ? <ActivityIndicator color={colors.surface} /> : <Save size={17} color={colors.surface} />}<Text style={{ color: colors.surface, fontWeight: '700' }}>{saving ? 'جارٍ الحفظ…' : 'حفظ رقم التواصل'}</Text></Pressable>
          {!!saved && <Pressable accessibilityLabel="حذف رقم التواصل" onPress={() => void save(true)} disabled={busy} style={styles.button}><Trash2 size={17} color={colors.danger} /><Text style={{ color: colors.danger }}>حذف الرقم</Text></Pressable>}
        </View>
        <Text style={[styles.hint, { color: colors.muted }]}>{dirty ? 'لديك تغييرات غير محفوظة.' : saved?.is_visible && !restricted ? 'الحالة المحفوظة: ظاهر في ملفك العام.' : saved ? 'الحالة المحفوظة: مخفي عن الآخرين.' : 'لم تُضف رقم تواصل بعد.'}</Text>
      </>
    )}
  </View>;
}

const styles = StyleSheet.create({
  card: { borderTopWidth: 1, paddingTop: 18, gap: 12 },
  row: { flexDirection: 'row-reverse', alignItems: 'center', gap: 10 },
  title: { fontSize: 15, fontWeight: '700', textAlign: 'right' },
  label: { fontSize: 13, fontWeight: '700', textAlign: 'right' },
  hint: { fontSize: 12, lineHeight: 20, textAlign: 'right' },
  input: { borderWidth: 1, borderRadius: 12, minHeight: 48, paddingHorizontal: 12, fontSize: 16, textAlign: 'left', writingDirection: 'ltr' },
  button: { minHeight: 44, borderRadius: 12, paddingHorizontal: 12, flexDirection: 'row-reverse', alignItems: 'center', justifyContent: 'center', gap: 6 },
  loadingState: { gap: 14, paddingVertical: 4 },
  skeletonHeader: { flexDirection: 'row-reverse', alignItems: 'center', gap: 10 },
  skeletonIcon: { width: 40, height: 40, borderRadius: 13 },
  skeletonHeading: { flex: 1, alignItems: 'flex-end', gap: 7 },
  skeletonLine: { height: 9, borderRadius: 99 },
  skeletonCopy: { alignItems: 'flex-end', gap: 7 },
  skeletonInput: { minHeight: 48, borderWidth: 1, borderRadius: 12 },
  skeletonPrivacy: { minHeight: 56, flexDirection: 'row-reverse', alignItems: 'center', gap: 10 },
  skeletonSwitch: { width: 50, height: 30, borderRadius: 16, padding: 4, justifyContent: 'center', alignItems: 'flex-start' },
  skeletonSwitchThumb: { width: 22, height: 22, borderRadius: 11 },
  skeletonActions: { flexDirection: 'row-reverse', gap: 8 },
  skeletonAction: { flex: 1, minHeight: 44, borderRadius: 12 },
  skeletonActionSecondary: { minWidth: 100, minHeight: 44, borderRadius: 12, borderWidth: 1 },
  recovery: { alignItems: 'center', gap: 8, paddingHorizontal: 8, paddingVertical: 16 },
  recoveryIcon: { width: 42, height: 42, borderRadius: 14, alignItems: 'center', justifyContent: 'center' },
  recoveryTitle: { fontSize: 14, fontWeight: '800', textAlign: 'center' },
  retryButton: { minHeight: 44, borderWidth: 1, borderRadius: 12, paddingHorizontal: 16, flexDirection: 'row-reverse', alignItems: 'center', justifyContent: 'center', gap: 7, marginTop: 4 },
});
