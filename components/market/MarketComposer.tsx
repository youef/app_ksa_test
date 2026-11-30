import { useEffect, useRef, useState, type ReactNode } from 'react';
import { ActivityIndicator, Image, KeyboardAvoidingView, Platform, ScrollView, StyleSheet, Text, View, type TextInputProps } from 'react-native';
import { router } from 'expo-router';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Camera, Check, ImagePlus, ImageOff, MapPin, ShieldCheck, ChevronLeft, X, Star, RefreshCw, LockKeyhole } from 'lucide-react-native';
import { OasisPressable as Pressable, OasisTextInput as TextInput } from '@/components/oasis/OasisPrimitives';
import { useTheme } from '@/context/ThemeContext';
import { AppHeader } from '@/components/shared/AppHeader';
import type { LocalServiceImage } from '@/lib/serviceUpload';
import type { PublishingProfile } from '@/hooks/useMarketPublisher';

export function MarketComposer({ title, children, steps = [], step = 0, onBack, onNext, action, busy, disabled, error }: { title: string; children: ReactNode; steps?: string[]; step?: number; onBack: () => void; onNext: () => void; action: string; busy?: boolean; disabled?: boolean; error?: string }) {
  const { colors: c } = useTheme(); const insets = useSafeAreaInsets(); const scroll = useRef<ScrollView>(null);
  useEffect(() => { scroll.current?.scrollTo({ y: 0, animated: false }); }, [step]);
  return <KeyboardAvoidingView style={{ flex: 1, backgroundColor: 'transparent' }} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
    <AppHeader title={title} onBackPress={() => { if (!busy) onBack(); }} fallbackRoute="/market" />
    <ScrollView ref={scroll} keyboardShouldPersistTaps="handled" showsVerticalScrollIndicator={false} contentContainerStyle={s.content}>
      {steps.length ? <View style={s.steps}>{steps.map((label, i) => <View key={label} style={s.step}><View style={[s.stepNumber, { backgroundColor: i <= step ? '#047857' : c.surface, borderColor: i <= step ? '#047857' : c.line }]}>{i < step ? <Check size={12} color="#FFFFFF" /> : <Text style={{ color: i <= step ? '#FFFFFF' : c.muted, fontSize: 10 }}>{i + 1}</Text>}</View><Text style={[s.stepText, { color: i === step ? c.primary : c.muted }]}>{label}</Text></View>)}</View> : null}
      {children}
      {error ? <View accessibilityRole="alert" style={[s.notice, { backgroundColor: c.dangerSoft }]}><Text style={{ color: c.danger, lineHeight: 22, textAlign: 'right' }}>{error}</Text></View> : null}
    </ScrollView>
    <View style={[s.footer, { backgroundColor: c.surface, borderColor: c.line, paddingBottom: Math.max(insets.bottom, 12) }]}><View style={s.footerInner}><Pressable oasisKind="plain" disabled={busy} accessibilityLabel={step ? 'الرجوع للخطوة السابقة' : 'إلغاء الإضافة'} onPress={onBack} style={[s.cancel, { borderColor: c.line }]}><Text style={{ color: c.muted, fontSize: 12 }}>{step ? 'رجوع' : 'إلغاء'}</Text></Pressable><Pressable oasisKind="plain" accessibilityLabel={action} disabled={busy || disabled} onPress={onNext} style={[s.primary, { opacity: busy || disabled ? .5 : 1 }]}>{busy ? <ActivityIndicator color="#FFFFFF" size="small" /> : <ChevronLeft size={18} color="#FFFFFF" />}<Text style={s.primaryText}>{busy ? 'جارٍ الحفظ…' : action}</Text></Pressable></View></View>
  </KeyboardAvoidingView>;
}

export function MarketSection({ title, hint, children }: { title: string; hint?: string; children: ReactNode }) {
  const { colors: c } = useTheme();
  return <View style={[s.section, { backgroundColor: c.surface, borderColor: c.line }]}><Text style={[s.sectionTitle, { color: c.ink }]}>{title}</Text>{hint ? <Text style={[s.hint, { color: c.muted }]}>{hint}</Text> : null}{children}</View>;
}
export function MarketField({ label, error, ...props }: TextInputProps & { label: string; error?: string }) {
  const { colors: c } = useTheme();
  return <View style={{ gap: 7 }}><View style={s.labelRow}><Text style={[s.label, { color: c.ink }]}>{label}</Text>{props.maxLength ? <Text style={[s.hint, { color: c.muted }]}>{props.value?.length || 0} / {props.maxLength}</Text> : null}</View><TextInput {...props} accessibilityLabel={props.accessibilityLabel || label} aria-invalid={Boolean(error)} placeholderTextColor={c.muted} textAlign="right" textAlignVertical={props.multiline ? 'top' : 'center'} style={[s.input, { color: c.ink, borderColor: error ? c.danger : c.line, backgroundColor: c.surface }, props.multiline && s.multiline, props.style]} />{error ? <Text accessibilityRole="alert" style={{ color: c.danger, fontSize: 11, textAlign: 'right', lineHeight: 20 }}>{error}</Text> : null}</View>;
}
export function MarketChoice({ label, active, disabled, onPress }: { label: string; active: boolean; disabled?: boolean; onPress: () => void }) {
  const { colors: c } = useTheme();
  return <Pressable oasisKind="plain" accessibilityState={{ selected: active }} disabled={disabled} onPress={onPress} style={[s.chip, { backgroundColor: active ? '#047857' : c.surface, borderColor: active ? '#047857' : c.line }]}><Text style={{ color: active ? '#FFFFFF' : c.ink, fontSize: 11, fontWeight: '600' }}>{label}</Text></Pressable>;
}
export function AutomaticMarketLocation({ profile, error, onRetry, busy }: { profile: PublishingProfile | null; error?: string; onRetry: () => void; busy?: boolean }) {
  const { colors: c } = useTheme();
  return <View style={[s.location, { backgroundColor: c.soft, borderColor: c.line }]}><MapPin size={21} color={c.primary} /><View style={{ flex: 1, gap: 4, alignItems: 'flex-end' }}><Text style={[s.label, { color: c.primary }]}>موقع النشر التلقائي</Text><Text style={{ color: c.ink, fontSize: 12, fontWeight: '600', textAlign: 'right' }}>{[profile?.city, profile?.district && `حي ${profile.district.replace(/^حي\s+/u, '')}`].filter(Boolean).join(' · ') || 'لم يُحدد الموقع بعد'}</Text><Text style={[s.hint, { color: error ? c.danger : c.muted }]}>{error || 'من موقع حسابك · دون مشاركة إحداثياتك الدقيقة'}</Text></View>{error ? <Pressable oasisKind="plain" accessibilityLabel="إعادة تحديد موقع النشر" disabled={busy} onPress={onRetry} style={s.iconButton}><RefreshCw size={20} color={c.primary} /></Pressable> : <Check size={17} color={c.primary} />}</View>;
}
export function PublisherIdentity({ profile, business }: { profile: PublishingProfile | null; business: boolean }) {
  const { colors: c } = useTheme();
  return <View style={[s.identity, { backgroundColor: c.surface, borderColor: c.line }]}><View style={[s.identityIcon, { backgroundColor: c.soft }]}><ShieldCheck size={22} color={c.primary} /></View><View style={{ flex: 1, alignItems: 'flex-end', gap: 3 }}><Text style={[s.hint, { color: c.muted }]}>{business ? 'ينشر باسم منشأتك المعتمدة' : profile?.role === 'admin' ? 'صلاحية إدارة السوق' : 'حساب مهني معتمد'}</Text><Text style={[s.label, { color: c.ink }]}>{profile?.freelance_trade || profile?.display_name || profile?.username || 'حسابك'}</Text></View></View>;
}
function MarketImageTile({ image, index, isCover, busy, onRemove, onMakeCover }: { image: LocalServiceImage; index: number; isCover: boolean; busy?: boolean; onRemove: () => void; onMakeCover: () => void }) {
  const { colors: c } = useTheme();
  const [failed, setFailed] = useState(false);
  return <View style={[s.photo, { borderColor: c.line }]}>
    {failed
      ? <View style={[StyleSheet.absoluteFillObject, { backgroundColor: c.soft, alignItems: 'center', justifyContent: 'center', gap: 7, padding: 8 }]}>
          <View accessible={false}><ImageOff size={26} color={c.muted} /></View>
          <Text accessibilityRole="text" style={{ color: c.muted, fontSize: 10, lineHeight: 16, textAlign: 'center' }}>تعذر تحميل المعاينة</Text>
        </View>
      : <Image source={{ uri: image.uri }} accessibilityLabel={`معاينة صورة العرض ${index + 1}`} onError={() => setFailed(true)} style={StyleSheet.absoluteFillObject} />}
    <Pressable oasisKind="plain" disabled={busy} accessibilityRole="button" accessibilityLabel={`إزالة الصورة ${index + 1}`} onPress={onRemove} style={s.removePhoto}><X size={16} color="#FFFFFF" /></Pressable>
    {isCover
      ? <View style={s.cover}><Text style={s.coverText}>الغلاف</Text></View>
      : <Pressable oasisKind="plain" disabled={busy} accessibilityRole="button" accessibilityLabel={`جعل الصورة ${index + 1} غلافًا`} onPress={onMakeCover} style={s.cover}><Star size={12} color="#FFFFFF" /><Text style={s.coverText}>تعيين غلاف</Text></Pressable>}
  </View>;
}

export function MarketImages({ images, setImages, onPick, max, busy }: { images: LocalServiceImage[]; setImages: (images: LocalServiceImage[]) => void; onPick: (camera: boolean) => void; max: number; busy?: boolean }) {
  const { colors: c } = useTheme();
  return <View style={{ gap: 12 }}>
    <View style={s.imageActions}>
      <Pressable oasisKind="plain" disabled={busy || images.length >= max} accessibilityLabel="اختيار صور العرض" onPress={() => onPick(false)} style={[s.pickImage, { backgroundColor: c.soft }]}><ImagePlus size={20} color={c.primary} /><Text style={{ color: c.primary, fontSize: 12, fontWeight: '600' }}>اختيار {max === 1 ? 'صورة' : 'صور'}</Text></Pressable>
      {Platform.OS !== 'web' ? <Pressable oasisKind="plain" disabled={busy || images.length >= max} onPress={() => onPick(true)} accessibilityLabel="التقاط صورة للعرض" style={[s.pickImage, { borderColor: c.line, borderWidth: 1 }]}><Camera size={20} color={c.primary} /><Text style={{ color: c.primary, fontSize: 12 }}>الكاميرا</Text></Pressable> : null}
    </View>
    {images.length ? <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={s.photos}>{images.map((image, i) => <MarketImageTile key={image.uri} image={image} index={i} isCover={i === 0} busy={busy} onRemove={() => setImages(images.filter((_, n) => n !== i))} onMakeCover={() => setImages([image, ...images.filter((_, n) => n !== i)])} />)}</ScrollView> : null}
  </View>;
}

export function MarketAccessState({ loading, error, onRetry, title = 'النشر للحسابات المهنية الموثقة' }: { loading?: boolean; error?: string; onRetry?: () => void; title?: string }) {
  const { colors: c } = useTheme();
  return <View style={{ flex: 1, backgroundColor: 'transparent' }}><AppHeader title="إضافة إلى السوق" fallbackRoute="/market" /><View style={s.accessCenter}><View style={[s.accessCard, { backgroundColor: c.surface, borderColor: c.line }]}>{loading ? <ActivityIndicator color={c.primary} size="large" /> : <LockKeyhole size={34} color={c.primary} />}<Text style={[s.accessTitle, { color: c.ink }]}>{loading ? 'جارٍ تأكيد صلاحيات وموقع الحساب…' : title}</Text>{!loading ? <><Text style={[s.hint, { color: c.muted, textAlign: 'center' }]}>{error || 'المنتجات للتاجر المعتمد، والخدمات للحساب المهني المعتمد. يمكنك تصفح السوق والتواصل مع مقدمي العروض.'}</Text><Pressable oasisKind="plain" onPress={error && onRetry ? onRetry : () => router.push('/profile?tab=verification')} style={s.primary}><Text style={s.primaryText}>{error ? 'إعادة المحاولة' : 'مراجعة توثيق حسابي'}</Text></Pressable><Pressable oasisKind="plain" style={s.cancel} onPress={() => router.replace('/market')}><Text style={{ color: c.primary }}>تصفح السوق</Text></Pressable></> : null}</View></View></View>;
}
export const marketComposerStyles = StyleSheet.create({ row: { flexDirection: 'row-reverse', gap: 9 }, wrap: { flexDirection: 'row-reverse', flexWrap: 'wrap', gap: 7 } });
const s = StyleSheet.create({
  content: { padding: 16, paddingBottom: 24, gap: 14, width: '100%', maxWidth: 720, alignSelf: 'center' },
  steps: { flexDirection: 'row-reverse', gap: 6, marginBottom: 4 }, step: { flex: 1, flexDirection: 'row-reverse', alignItems: 'center', justifyContent: 'center', gap: 5 }, stepNumber: { width: 21, height: 21, borderRadius: 11, borderWidth: 1, alignItems: 'center', justifyContent: 'center' }, stepText: { fontSize: 10, fontWeight: '600' },
  section: { borderRadius: 18, borderWidth: 1, padding: 16, gap: 13 }, sectionTitle: { fontSize: 14, fontWeight: '700', textAlign: 'right' }, hint: { fontSize: 10, lineHeight: 19, textAlign: 'right' }, label: { fontSize: 12, fontWeight: '600', textAlign: 'right' }, labelRow: { flexDirection: 'row-reverse', justifyContent: 'space-between', alignItems: 'center', gap: 6 }, input: { minHeight: 48, borderWidth: 1, borderRadius: 13, padding: 12, fontSize: 16 }, multiline: { minHeight: 120, lineHeight: 25 },
  footer: { borderTopWidth: 1, paddingHorizontal: 16, paddingTop: 12 }, footerInner: { width: '100%', maxWidth: 688, alignSelf: 'center', flexDirection: 'row-reverse', gap: 10 }, primary: { flex: 1, minHeight: 48, paddingHorizontal: 18, borderRadius: 24, backgroundColor: '#047857', flexDirection: 'row-reverse', gap: 8, alignItems: 'center', justifyContent: 'center' }, primaryText: { fontSize: 13, fontWeight: '700', color: '#FFFFFF' }, cancel: { minWidth: 75, minHeight: 46, paddingHorizontal: 14, borderRadius: 24, borderWidth: 1, borderColor: 'transparent', alignItems: 'center', justifyContent: 'center' },
  chip: { minHeight: 40, paddingHorizontal: 12, paddingVertical: 8, borderRadius: 20, borderWidth: 1, alignItems: 'center', justifyContent: 'center' }, notice: { padding: 12, borderRadius: 13 }, location: { flexDirection: 'row-reverse', alignItems: 'center', gap: 10, borderRadius: 16, borderWidth: 1, padding: 13 }, identity: { flexDirection: 'row-reverse', alignItems: 'center', gap: 10, borderWidth: 1, borderRadius: 16, padding: 12 }, identityIcon: { width: 40, height: 40, borderRadius: 20, alignItems: 'center', justifyContent: 'center' }, iconButton: { width: 44, height: 44, alignItems: 'center', justifyContent: 'center' },
  imageActions: { flexDirection: 'row-reverse', gap: 8 }, pickImage: { flex: 1, minHeight: 48, borderRadius: 13, flexDirection: 'row-reverse', gap: 8, alignItems: 'center', justifyContent: 'center' }, photos: { flexDirection: 'row-reverse', gap: 10 }, photo: { width: 140, height: 155, borderWidth: 1, borderRadius: 14, overflow: 'hidden' }, removePhoto: { position: 'absolute', top: 5, left: 5, width: 32, height: 32, borderRadius: 16, backgroundColor: 'rgba(83,20,20,.85)', alignItems: 'center', justifyContent: 'center' }, cover: { position: 'absolute', left: 6, right: 6, bottom: 6, minHeight: 29, borderRadius: 9, backgroundColor: 'rgba(4,78,59,.88)', flexDirection: 'row-reverse', alignItems: 'center', justifyContent: 'center', gap: 5 }, coverText: { color: '#FFFFFF', fontSize: 10, fontWeight: '600' },
  accessCenter: { flex: 1, padding: 20, alignItems: 'center', justifyContent: 'center' }, accessCard: { width: '100%', maxWidth: 480, padding: 24, borderRadius: 22, borderWidth: 1, alignItems: 'center', gap: 18 }, accessTitle: { fontSize: 17, fontWeight: '700', lineHeight: 27, textAlign: 'center' },
});
