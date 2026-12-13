import React, { useCallback, useEffect, useState } from 'react';
import { ActivityIndicator, Alert, Modal, RefreshControl, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native';
import { router } from 'expo-router';
import { AppHeader } from '@/components/shared/AppHeader';
import { OasisPressable as Pressable, OasisSurface } from '@/components/oasis/OasisPrimitives';
import { OASIS } from '@/lib/oasis';
import { supabase } from '@/lib/supabase';
import { useBottomNavInset } from '@/lib/bottomNav';
import { Car, Users, Clock, MapPin, GraduationCap, CheckCircle2, XCircle, Bell, RefreshCw, MessageCircle, Play, Flag, UserRound, ShieldCheck, KeyRound, History, AlertTriangle } from 'lucide-react-native';

type Participant = {
  id: string;
  user_id: string;
  status: string;
  seats_booked: number;
  joined_at: string;
  confirmed_at?: string | null;
  boarded_at?: string | null;
  handed_over_at?: string | null;
  pickup_delay_notified_at?: string | null;
  handover_delay_notified_at?: string | null;
  display_name: string;
};

type Ride = {
  id: string;
  requester_id: string;
  title: string;
  description: string;
  city: string;
  district?: string | null;
  status: string;
  departure_time?: string | null;
  created_at: string;
  owner_name?: string;
  participants: Participant[];
};

type MyBooking = Participant & {
  ride: Ride;
};

type SafetyEvent = { id: string; participant_id: string; event_type: string; created_at: string };
type SafetyModalState = { mode: 'show' | 'verify'; title: string; participantId: string; codeKind: 'pickup' | 'handover'; code?: string } | null;

const safetyEventLabels: Record<string, string> = {
  pickup_code_issued: 'تم إصدار رمز الصعود',
  student_boarded: 'تم التحقق من صعود الطالب',
  handover_code_issued: 'تم إصدار رمز التسليم',
  student_handed_over: 'تم التحقق من استلام الطالب',
  pickup_delay_alerted: 'تنبيه تأخر الصعود',
  handover_delay_alerted: 'تنبيه تأخر تأكيد التسليم',
};

function SafetyTimeline({ events }: { events: SafetyEvent[] }) {
  if (!events.length) return null;
  return (
    <View style={styles.timeline}>
      <View style={styles.timelineHeading}><History size={13} color={OASIS.colors.primary}/><Text style={styles.timelineTitle}>سجل سلامة الرحلة</Text></View>
      {events.slice(0, 5).map(event => (
        <View key={event.id} style={styles.timelineRow}>
          <View style={styles.timelineDot}/>
          <Text style={styles.timelineText}>{safetyEventLabels[event.event_type] || 'تحديث على الرحلة'}</Text>
          <Text style={styles.timelineTime}>{new Date(event.created_at).toLocaleTimeString('ar-SA', { hour: '2-digit', minute: '2-digit' })}</Text>
        </View>
      ))}
    </View>
  );
}

const statusMeta: Record<string, { label: string; color: string; bg: string }> = {
  open: { label: 'متاح للطلبات', color: '#047857', bg: '#D1FAE5' },
  accepted: { label: 'تم قبول العرض', color: '#047857', bg: '#D1FAE5' },
  in_progress: { label: 'الرحلة جارية', color: '#1D4ED8', bg: '#DBEAFE' },
  pending: { label: 'بانتظار موافقة السائق', color: '#92400E', bg: '#FEF3C7' },
  confirmed: { label: 'تم تأكيد المقعد', color: '#047857', bg: '#D1FAE5' },
  onboard: { label: 'تم تأكيد الصعود', color: '#1D4ED8', bg: '#DBEAFE' },
  completed: { label: 'تم تأكيد الوصول', color: '#047857', bg: '#D1FAE5' },
  rejected: { label: 'لم تتم الموافقة', color: '#B91C1C', bg: '#FEE2E2' },
  cancelled: { label: 'ملغي', color: '#64748B', bg: '#F1F5F9' },
};

function TripProgress({ status }: { status: string }) {
  const steps = ['pending', 'confirmed', 'onboard', 'completed'];
  const activeIndex = steps.indexOf(status);
  if (status === 'rejected' || status === 'cancelled') {
    return <View style={styles.closedState}><Text style={styles.closedStateText}>{statusMeta[status]?.label || 'تم إغلاق الطلب'}</Text></View>;
  }
  return (
    <View style={styles.progressWrap}>
      {[
        { label: 'أُرسل', icon: '•' },
        { label: 'قُبل', icon: '✓' },
        { label: 'صعود', icon: '↗' },
        { label: 'وصول', icon: '⌂' },
      ].map((step, index) => {
        const done = activeIndex >= index;
        return (
          <View key={step.label} style={styles.progressStep}>
            <View style={[styles.progressDot, done && styles.progressDotDone]}>
              <Text style={[styles.progressDotText, done && styles.progressDotTextDone]}>{step.icon}</Text>
            </View>
            <Text style={[styles.progressLabel, done && styles.progressLabelDone]}>{step.label}</Text>
            {index < 3 ? <View style={[styles.progressLine, activeIndex > index && styles.progressLineDone]} /> : null}
          </View>
        );
      })}
    </View>
  );
}

function StatusPill({ status }: { status: string }) {
  const meta = statusMeta[status] || { label: status, color: '#475569', bg: '#F1F5F9' };
  return <View style={[styles.statusPill, { backgroundColor: meta.bg }]}><Text style={[styles.statusText, { color: meta.color }]}>{meta.label}</Text></View>;
}

export default function CarpoolingDashboardScreen() {
  const bottomNavInset = useBottomNavInset();
  const [tab, setTab] = useState<'rider' | 'driver'>('rider');
  const [bookings, setBookings] = useState<MyBooking[]>([]);
  const [rides, setRides] = useState<Ride[]>([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [safetyModal, setSafetyModal] = useState<SafetyModalState>(null);
  const [safetyInput, setSafetyInput] = useState('');
  const [eventsByParticipant, setEventsByParticipant] = useState<Record<string, SafetyEvent[]>>({});

  const loadDashboard = useCallback(async () => {
    try {
      const { data: authData, error: authError } = await supabase.auth.getUser();
      if (authError || !authData.user) {
        setBookings([]);
        setRides([]);
        return;
      }
      const userId = authData.user.id;
      const { data: myParticipantRows, error: participantError } = await supabase
        .from('carpool_participants')
        .select('id,carpool_request_id,user_id,status,seats_booked,joined_at,confirmed_at,boarded_at,handed_over_at,pickup_delay_notified_at,handover_delay_notified_at')
        .eq('user_id', userId)
        .order('joined_at', { ascending: false });
      if (participantError) throw participantError;

      const bookingRequestIds = [...new Set((myParticipantRows || []).map((row: any) => row.carpool_request_id))];
      let bookingRequests: any[] = [];
      if (bookingRequestIds.length) {
        const { data, error } = await supabase
          .from('requests')
          .select('id,requester_id,title,description,city,district,status,departure_time,created_at,profiles:requester_id(display_name)')
          .in('id', bookingRequestIds);
        if (error) throw error;
        bookingRequests = data || [];
      }
      const bookingMap = new Map(bookingRequests.map((row: any) => [row.id, row]));
      setBookings((myParticipantRows || []).flatMap((row: any) => {
        const request: any = bookingMap.get(row.carpool_request_id);
        if (!request) return [];
        return [{
          ...row,
          display_name: request.profiles?.display_name || 'مقدم الرحلة',
          ride: { ...request, owner_name: request.profiles?.display_name || 'مقدم الرحلة', participants: [] },
        }];
      }));

      const { data: ownRows, error: ownError } = await supabase
        .from('requests')
        .select('id,requester_id,title,description,city,district,status,departure_time,created_at')
        .eq('requester_id', userId)
        .eq('request_type', 'carpooling')
        .order('created_at', { ascending: false })
        .limit(50);
      if (ownError) throw ownError;
      const ownIds = (ownRows || []).map((row: any) => row.id);
      let participants: any[] = [];
      if (ownIds.length) {
        const { data, error } = await supabase
          .from('carpool_participants')
          .select('id,carpool_request_id,user_id,status,seats_booked,joined_at,confirmed_at,boarded_at,handed_over_at,pickup_delay_notified_at,handover_delay_notified_at,profiles:user_id(display_name)')
          .in('carpool_request_id', ownIds)
          .order('joined_at', { ascending: false });
        if (error) throw error;
        participants = data || [];
      }
      const offeredRides = (ownRows || []).filter((row: any) =>
        /نوع المشاركة:\s*عرض/.test(row.description || '') || /مقاعد لتوصيل مدرسي/.test(row.title || '')
      );
      setRides(offeredRides.map((row: any) => ({
        ...row,
        participants: participants.filter((person: any) => person.carpool_request_id === row.id).map((person: any) => ({
          ...person,
          display_name: person.profiles?.display_name || 'راكب من الحي',
        })),
      })));
      const participantIds = [...new Set([
        ...(myParticipantRows || []).map((row: any) => row.id),
        ...participants.map((row: any) => row.id),
      ])];
      if (participantIds.length) {
        const { data: safetyEvents, error: eventsError } = await supabase
          .from('carpool_safety_events')
          .select('id,participant_id,event_type,created_at')
          .in('participant_id', participantIds)
          .order('created_at', { ascending: false });
        if (eventsError) throw eventsError;
        const grouped: Record<string, SafetyEvent[]> = {};
        (safetyEvents || []).forEach((event: SafetyEvent) => {
          grouped[event.participant_id] = [...(grouped[event.participant_id] || []), event];
        });
        setEventsByParticipant(grouped);
      } else {
        setEventsByParticipant({});
      }
    } catch (error) {
      console.warn('Carpool dashboard load failed:', error);
      Alert.alert('تعذر تحميل لوحة الرحلات', error instanceof Error ? error.message : 'حاول تحديث الصفحة.');
    } finally {
      setLoading(false);
      setRefreshing(false);
    }
  }, []);

  useEffect(() => {
    loadDashboard();
    const channel = supabase.channel('carpool-dashboard-updates')
      .on('postgres_changes', { event: '*', schema: 'public', table: 'carpool_participants' }, () => { void loadDashboard(); })
      .on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'requests' }, () => { void loadDashboard(); })
      .subscribe();
    return () => { void supabase.removeChannel(channel); };
  }, [loadDashboard]);

  const changeParticipantStatus = async (participant: Participant, status: string, successText: string) => {
    if (busyId) return;
    setBusyId(participant.id);
    try {
      const update: Record<string, any> = { status };
      if (status === 'confirmed') update.confirmed_at = new Date().toISOString();
      if (status === 'cancelled') update.cancelled_at = new Date().toISOString();
      const { error } = await supabase.from('carpool_participants').update(update).eq('id', participant.id);
      if (error) throw error;
      await loadDashboard();
      Alert.alert('تم التحديث', successText);
    } catch (error) {
      const message = error instanceof Error ? error.message : 'حاول مرة أخرى.';
      Alert.alert('تعذر تحديث الطلب', message.includes('NO_SEATS_AVAILABLE') ? 'اكتملت المقاعد المتاحة لهذا العرض.' : message);
    } finally {
      setBusyId(null);
    }
  };


  const issueSafetyCode = async (participantId: string, codeKind: 'pickup' | 'handover') => {
    if (busyId) return;
    setBusyId(participantId);
    try {
      const { data, error } = await supabase.rpc('carpool_issue_safety_code', { p_participant_id: participantId, p_code_kind: codeKind });
      if (error) throw error;
      setSafetyInput('');
      setSafetyModal({ mode: 'show', title: codeKind === 'pickup' ? 'رمز صعود الطالب' : 'رمز تسليم الطالب', participantId, codeKind, code: String(data) });
      await loadDashboard();
    } catch (error) {
      Alert.alert('تعذر إنشاء الرمز', error instanceof Error ? error.message : 'حاول مرة أخرى.');
    } finally { setBusyId(null); }
  };

  const verifySafetyCode = async () => {
    if (!safetyModal || safetyModal.mode !== 'verify' || safetyInput.trim().length !== 8) {
      Alert.alert('تحقق من الرمز', 'أدخل الرمز المكوّن من 8 أحرف.');
      return;
    }
    setBusyId(safetyModal.participantId);
    try {
      const { data, error } = await supabase.rpc('carpool_verify_safety_code', {
        p_participant_id: safetyModal.participantId, p_code_kind: safetyModal.codeKind, p_code: safetyInput.trim().toUpperCase(),
      });
      if (error) throw error;
      if (!data) {
        Alert.alert('الرمز غير صحيح', 'تأكد من الرمز أو اطلب رمزاً جديداً. تنتهي صلاحيته خلال 15 دقيقة وبعد 5 محاولات يلزم إصدار رمز جديد.');
        return;
      }
      const kind = safetyModal.codeKind;
      setSafetyModal(null);
      setSafetyInput('');
      await loadDashboard();
      Alert.alert('تم التحقق بنجاح', kind === 'pickup' ? 'تم تسجيل صعود الطالب وإشعار ولي الأمر.' : 'تم تسجيل استلام الطالب وإشعار مقدم التوصيل.');
    } catch (error) {
      Alert.alert('تعذر التحقق', error instanceof Error ? error.message : 'حاول مرة أخرى.');
    } finally { setBusyId(null); }
  };

  const openSafetyVerifier = (participantId: string, codeKind: 'pickup' | 'handover') => {
    setSafetyInput('');
    setSafetyModal({ mode: 'verify', title: codeKind === 'pickup' ? 'التحقق من رمز الصعود' : 'تأكيد استلام الطالب', participantId, codeKind });
  };

  const changeRideStatus = async (ride: Ride, status: string) => {
    const confirmText = status === 'in_progress' ? 'بدء الرحلة الآن؟' : status === 'completed' ? 'تأكيد انتهاء الرحلة؟' : 'إلغاء عرض التوصيل؟';
    Alert.alert(confirmText, 'سيتم تحديث حالة الرحلة وإظهارها في لوحة المتابعة.', [
      { text: 'رجوع', style: 'cancel' },
      { text: 'تأكيد', style: status === 'cancelled' ? 'destructive' : 'default', onPress: async () => {
        setBusyId(ride.id);
        try {
          const { error } = await supabase.from('requests').update({ status }).eq('id', ride.id);
          if (error) throw error;
          await loadDashboard();
        } catch (error) {
          Alert.alert('تعذر تحديث الرحلة', error instanceof Error ? error.message : 'حاول مرة أخرى.');
        } finally { setBusyId(null); }
      }},
    ]);
  };

  const openChat = async (userId: string) => {
    const { data, error } = await supabase.rpc('hayna_get_or_create_direct_conversation', { p_target: userId });
    if (error || !data) router.push({ pathname: '/conversation', params: { target: userId } });
    else router.push({ pathname: '/conversation', params: { id: data } });
  };

  const onRefresh = () => { setRefreshing(true); void loadDashboard(); };
  const pendingCount = rides.reduce((sum, ride) => sum + ride.participants.filter(person => person.status === 'pending').length, 0);
  const activeBookingCount = bookings.filter(item => ['pending', 'confirmed', 'onboard'].includes(item.status)).length;

  return (
    <View style={styles.screen}>
      <AppHeader variant="sub" title="لوحة رحلاتي" subtitle="تابع طلبات المقاعد وعروض التوصيل" fallbackRoute="/carpooling" />
      <ScrollView
        contentContainerStyle={[styles.content, { paddingBottom: bottomNavInset + 28 }]}
        refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} tintColor={OASIS.colors.primary} />}
        showsVerticalScrollIndicator={false}
      >
        <View style={styles.summaryRow}>
          <OasisSurface oasisSurface="card" style={styles.summaryCard}>
            <Users size={19} color={OASIS.colors.primary} />
            <Text style={styles.summaryNumber}>{activeBookingCount}</Text>
            <Text style={styles.summaryLabel}>طلباتي كراكب</Text>
          </OasisSurface>
          <OasisSurface oasisSurface="card" style={styles.summaryCard}>
            <Bell size={19} color="#D97706" />
            <Text style={styles.summaryNumber}>{pendingCount}</Text>
            <Text style={styles.summaryLabel}>طلبات تنتظر ردك</Text>
          </OasisSurface>
          <OasisSurface oasisSurface="card" style={styles.summaryCard}>
            <Car size={19} color="#0F766E" />
            <Text style={styles.summaryNumber}>{rides.length}</Text>
            <Text style={styles.summaryLabel}>عروضي</Text>
          </OasisSurface>
        </View>

        <View style={styles.tabRow}>
          <Pressable oasisKind="chip" onPress={() => setTab('rider')} style={[styles.tab, tab === 'rider' && styles.activeTab]}>
            <Users size={15} color={tab === 'rider' ? '#fff' : OASIS.colors.primary} />
            <Text style={[styles.tabLabel, tab === 'rider' && styles.activeTabLabel]}>أنا راكب</Text>
          </Pressable>
          <Pressable oasisKind="chip" onPress={() => setTab('driver')} style={[styles.tab, tab === 'driver' && styles.activeTab]}>
            <Car size={15} color={tab === 'driver' ? '#fff' : OASIS.colors.primary} />
            <Text style={[styles.tabLabel, tab === 'driver' && styles.activeTabLabel]}>أعلن توصيل</Text>
            {pendingCount > 0 && <View style={styles.countBadge}><Text style={styles.countBadgeText}>{pendingCount}</Text></View>}
          </Pressable>
        </View>

        {loading ? (
          <View style={styles.loading}><ActivityIndicator size="large" color={OASIS.colors.primary}/><Text style={styles.muted}>جارٍ تحميل رحلاتك...</Text></View>
        ) : tab === 'rider' ? (
          bookings.length === 0 ? (
            <OasisSurface oasisSurface="card" style={styles.empty}>
              <Users size={34} color="#94A3B8"/>
              <Text style={styles.emptyTitle}>لا توجد طلبات مقاعد حتى الآن</Text>
              <Text style={styles.muted}>عندما تطلب مقعداً من أي عرض، سيظهر هنا إثبات الطلب وحالته.</Text>
              <Pressable oasisKind="action" style={styles.primaryButton} onPress={() => router.push('/carpooling')}>
                <Text style={styles.buttonText}>استكشف عروض التوصيل</Text>
              </Pressable>
            </OasisSurface>
          ) : bookings.map(item => (
            <OasisSurface oasisSurface="card" key={item.id} style={styles.itemCard}>
              <View style={styles.itemTop}>
                <View style={{ flex: 1, gap: 5 }}>
                  <Text style={styles.itemTitle}>{item.ride.title}</Text>
                  <Text style={styles.muted}>مقدم الرحلة: {item.ride.owner_name}</Text>
                </View>
                <StatusPill status={item.status}/>
              </View>
              <View style={styles.detailRow}><GraduationCap size={14} color={OASIS.colors.primary}/><Text style={styles.detailText}>{item.ride.description?.split('\n')[0] || 'توصيل مدرسي'}</Text></View>
              <View style={styles.detailRow}><MapPin size={14} color={OASIS.colors.muted}/><Text style={styles.detailText}>{item.ride.district || 'الحي'} · {item.ride.city}</Text></View>
              <View style={styles.detailRow}><Clock size={14} color={OASIS.colors.muted}/><Text style={styles.detailText}>أرسلت الطلب: {new Date(item.joined_at).toLocaleString('ar-SA')}</Text></View>\n              <TripProgress status={item.status} />
              {item.status === 'confirmed' && (
                <View style={styles.safetyAction}>
                  <KeyRound size={17} color={OASIS.colors.primary}/>
                  <View style={{ flex: 1, gap: 3 }}><Text style={styles.safetyActionTitle}>رمز صعود الطالب</Text><Text style={styles.muted}>أنشئ رمزاً مؤقتاً وشاركه مع السائق عند الصعود.</Text></View>
                  <Pressable oasisKind="action" style={styles.primaryButton} disabled={busyId === item.id} onPress={() => issueSafetyCode(item.id, 'pickup')}><Text style={styles.buttonText}>إنشاء الرمز</Text></Pressable>
                </View>
              )}
              {item.status === 'onboard' && (
                <View style={styles.safetyAction}>
                  <ShieldCheck size={17} color={OASIS.colors.primary}/>
                  <View style={{ flex: 1, gap: 3 }}><Text style={styles.safetyActionTitle}>تأكيد استلام الطالب</Text><Text style={styles.muted}>أدخل رمز التسليم الذي أنشأه مقدم التوصيل.</Text></View>
                  <Pressable oasisKind="action" style={styles.primaryButton} onPress={() => openSafetyVerifier(item.id, 'handover')}><Text style={styles.buttonText}>إدخال الرمز</Text></Pressable>
                </View>
              )}
              {['pending','confirmed'].includes(item.status) && (
                <View style={styles.actionRow}>
                  <Pressable oasisKind="action" style={styles.secondaryButton} disabled={busyId === item.id} onPress={() => changeParticipantStatus(item, 'cancelled', 'تم إلغاء طلب المقعد.')}>
                    <XCircle size={15} color="#B91C1C"/><Text style={styles.cancelText}>إلغاء الطلب</Text>
                  </Pressable>
                  <Pressable oasisKind="action" style={styles.secondaryButton} onPress={() => openChat(item.ride.requester_id)}>
                    <MessageCircle size={15} color={OASIS.colors.primary}/><Text style={styles.secondaryText}>مراسلة المقدم</Text>
                  </Pressable>
                </View>
              )}
            </OasisSurface>
          ))
        ) : (
          rides.length === 0 ? (
            <OasisSurface oasisSurface="card" style={styles.empty}>
              <Car size={34} color="#94A3B8"/>
              <Text style={styles.emptyTitle}>لم تنشر عرض توصيل بعد</Text>
              <Text style={styles.muted}>انشر مقاعدك، وستظهر طلبات الركاب هنا فور وصولها.</Text>
              <Pressable oasisKind="action" style={styles.primaryButton} onPress={() => router.push({ pathname: '/ask', params: { type: 'school_transport' } })}>
                <Text style={styles.buttonText}>نشر عرض توصيل</Text>
              </Pressable>
            </OasisSurface>
          ) : rides.map(ride => (
            <OasisSurface oasisSurface="card" key={ride.id} style={styles.itemCard}>
              <View style={styles.itemTop}>
                <View style={{ flex: 1, gap: 5 }}>
                  <Text style={styles.itemTitle}>{ride.title}</Text>
                  <Text style={styles.muted}>{ride.district || 'الحي'} · {ride.city}</Text>
                </View>
                <StatusPill status={ride.status}/>
              </View>
              <View style={styles.detailRow}><Users size={14} color={OASIS.colors.primary}/><Text style={styles.detailText}>{ride.participants.length} طلب مقعد · {ride.participants.filter(p => p.status === 'pending').length} بانتظار موافقتك · {ride.participants.filter(p => ['confirmed','onboard'].includes(p.status)).length} مقعد مؤكد</Text></View>
              {ride.participants.length === 0 ? <Text style={styles.muted}>لم تصلك طلبات بعد. ستظهر هنا تلقائياً عند وصولها.</Text> : ride.participants.map(person => (
                <View key={person.id} style={styles.passengerRow}>
                  <View style={styles.passengerInfo}>
                    <View style={styles.avatar}><UserRound size={15} color={OASIS.colors.primary}/></View>
                    <View style={{ flex: 1, gap: 3 }}>
                      <Text style={styles.passengerName}>{person.display_name}</Text>
                      <Text style={styles.muted}>طلب في {new Date(person.joined_at).toLocaleString('ar-SA')}</Text>
                    </View>
                    <StatusPill status={person.status}/>
                  </View>
                  <SafetyTimeline events={eventsByParticipant[person.id] || []} />
                  {(person.pickup_delay_notified_at || person.handover_delay_notified_at) && <View style={styles.delayNotice}><AlertTriangle size={14} color="#B45309"/><Text style={styles.delayNoticeText}>تنبيه: يوجد تأخير يحتاج متابعة</Text></View>}
                  {person.status === 'pending' && (
                    <View style={styles.actionRow}>
                      <Pressable oasisKind="action" style={styles.primaryButton} disabled={busyId === person.id} onPress={() => changeParticipantStatus(person, 'confirmed', 'تم قبول طلب المقعد وإشعار الراكب.')}>
                        <CheckCircle2 size={15} color="#fff"/><Text style={styles.buttonText}>قبول الطلب</Text>
                      </Pressable>
                      <Pressable oasisKind="action" style={styles.secondaryButton} disabled={busyId === person.id} onPress={() => changeParticipantStatus(person, 'rejected', 'تم رفض الطلب وإشعار الراكب.')}>
                        <XCircle size={15} color="#B91C1C"/><Text style={styles.cancelText}>رفض</Text>
                      </Pressable>
                    </View>
                  )}
                  {person.status === 'confirmed' && (
                    <View style={styles.safetyAction}>
                      <KeyRound size={16} color={OASIS.colors.primary}/>
                      <Text style={[styles.safetyActionTitle, { flex: 1 }]}>تحقق من رمز الصعود</Text>
                      <Pressable oasisKind="action" style={styles.primaryButton} onPress={() => openSafetyVerifier(person.id, 'pickup')}><Text style={styles.buttonText}>تحقق</Text></Pressable>
                    </View>
                  )}
                  {person.status === 'onboard' && (
                    <View style={styles.safetyAction}>
                      <ShieldCheck size={16} color={OASIS.colors.primary}/>
                      <Text style={[styles.safetyActionTitle, { flex: 1 }]}>إنشاء رمز التسليم</Text>
                      <Pressable oasisKind="action" style={styles.primaryButton} disabled={busyId === person.id} onPress={() => issueSafetyCode(person.id, 'handover')}><Text style={styles.buttonText}>إنشاء الرمز</Text></Pressable>
                    </View>
                  )}
                  {['confirmed','onboard','completed'].includes(person.status) && (
                    <Pressable oasisKind="action" style={styles.secondaryButton} onPress={() => openChat(person.user_id)}>
                      <MessageCircle size={15} color={OASIS.colors.primary}/><Text style={styles.secondaryText}>مراسلة ولي الأمر</Text>
                    </Pressable>
                  )}
                </View>
              ))}
              {ride.status === 'open' && ride.participants.some(p => p.status === 'confirmed') && (
                <Pressable oasisKind="action" style={styles.primaryButton} disabled={busyId === ride.id} onPress={() => changeRideStatus(ride, 'in_progress')}>
                  <Play size={15} color="#fff"/><Text style={styles.buttonText}>بدء الرحلة</Text>
                </Pressable>
              )}
              {ride.status === 'in_progress' && (
                ride.participants.filter(p => ['pending','confirmed','onboard'].includes(p.status)).length === 0 ? (
                  <Pressable oasisKind="action" style={styles.primaryButton} disabled={busyId === ride.id} onPress={() => changeRideStatus(ride, 'completed')}><Flag size={15} color="#fff"/><Text style={styles.buttonText}>إنهاء الرحلة</Text></Pressable>
                ) : <View style={styles.delayNotice}><ShieldCheck size={14} color="#B45309"/><Text style={styles.delayNoticeText}>لا يمكن إنهاء الرحلة قبل تأكيد تسليم جميع الطلاب. المتبقي: {ride.participants.filter(p => ['pending','confirmed','onboard'].includes(p.status)).length}</Text></View>
              )}
              {['open','accepted'].includes(ride.status) && (
                <Pressable oasisKind="action" style={styles.secondaryButton} disabled={busyId === ride.id} onPress={() => changeRideStatus(ride, 'cancelled')}>
                  <XCircle size={15} color="#B91C1C"/><Text style={styles.cancelText}>إغلاق العرض</Text>
                </Pressable>
              )}
            </OasisSurface>
          ))
        )}
        <Pressable oasisKind="action" style={styles.refreshButton} onPress={onRefresh}>
          <RefreshCw size={15} color={OASIS.colors.primary}/><Text style={styles.secondaryText}>تحديث الحالات</Text>
        </Pressable>
        <Text style={styles.footnote}>يُستخدم رمز مؤقت لمطابقة الاستلام والتسليم. لا يتم تتبع الموقع الجغرافي، ويجب على ولي الأمر والسائق التأكد من هوية الطرف الآخر مباشرة.</Text>
      </ScrollView>
      <Modal visible={!!safetyModal} transparent animationType="fade" onRequestClose={() => setSafetyModal(null)}>
        <View style={styles.modalBackdrop}>
          <View style={styles.modalCard}>
            <View style={styles.modalIcon}><ShieldCheck size={25} color={OASIS.colors.primary}/></View>
            <Text style={styles.modalTitle}>{safetyModal?.title}</Text>
            {safetyModal?.mode === 'show' ? (
              <>
                <Text style={styles.modalHint}>رمز لمرة واحدة، صالح لمدة 15 دقيقة. لا تشاركه إلا مع الطرف المسؤول عن خطوة الاستلام أو التسليم.</Text>
                <Text selectable style={styles.safetyCode}>{safetyModal.code}</Text>
                <Text style={styles.modalHint}>بعد استخدامه يصبح غير صالح تلقائياً.</Text>
                <Pressable oasisKind="action" style={styles.primaryButton} onPress={() => setSafetyModal(null)}><Text style={styles.buttonText}>تم، إغلاق</Text></Pressable>
              </>
            ) : (
              <>
                <Text style={styles.modalHint}>أدخل الرمز المكوّن من 8 أحرف الذي يعرضه الطرف الآخر. بعد 5 محاولات يلزم إصدار رمز جديد.</Text>
                <TextInput value={safetyInput} onChangeText={value => setSafetyInput(value.toUpperCase().replace(/[^0-9A-F]/g, '').slice(0, 8))} placeholder="XXXXXXXX" autoCapitalize="characters" autoCorrect={false} maxLength={8} style={styles.codeInput} textAlign="center"/>
                <View style={styles.actionRow}>
                  <Pressable oasisKind="action" style={styles.secondaryButton} onPress={() => setSafetyModal(null)}><Text style={styles.secondaryText}>إلغاء</Text></Pressable>
                  <Pressable oasisKind="action" style={styles.primaryButton} disabled={busyId === safetyModal?.participantId || safetyInput.length !== 8} onPress={verifySafetyCode}><Text style={styles.buttonText}>تحقق وتأكيد</Text></Pressable>
                </View>
              </>
            )}
          </View>
        </View>
      </Modal>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: OASIS.colors.background },
  content: { padding: 14, gap: 12 },
  dashboardHero: { padding: 17, borderRadius: 22, backgroundColor: '#123B35', gap: 9, overflow: 'hidden' },
  heroTopline: { flexDirection: 'row-reverse', alignItems: 'center', justifyContent: 'space-between' },
  heroIcon: { width: 42, height: 42, borderRadius: 14, backgroundColor: 'rgba(255,255,255,0.14)', alignItems: 'center', justifyContent: 'center' },
  liveTag: { flexDirection: 'row-reverse', alignItems: 'center', gap: 6, backgroundColor: 'rgba(255,255,255,0.12)', paddingHorizontal: 10, paddingVertical: 6, borderRadius: 20 },
  liveDot: { width: 7, height: 7, borderRadius: 4, backgroundColor: '#6EE7B7' },
  liveTagText: { color: '#D1FAE5', fontSize: 10, fontWeight: '800' },
  heroTitle: { color: '#FFFFFF', fontSize: 19, fontWeight: '900', textAlign: 'right', marginTop: 3 },
  heroSubtitle: { color: '#D1E5DF', fontSize: 11, lineHeight: 19, textAlign: 'right' },
  heroFooter: { flexDirection: 'row-reverse', alignItems: 'center', gap: 6, borderTopWidth: 1, borderTopColor: 'rgba(255,255,255,0.15)', paddingTop: 10, marginTop: 2 },
  heroFooterText: { color: '#D1FAE5', fontSize: 10, fontWeight: '700' },
  progressWrap: { flexDirection: 'row-reverse', alignItems: 'flex-start', paddingHorizontal: 3, paddingTop: 5, paddingBottom: 2 },
  progressStep: { flex: 1, alignItems: 'center', position: 'relative', gap: 5 },
  progressDot: { width: 25, height: 25, borderRadius: 13, backgroundColor: '#E2E8F0', alignItems: 'center', justifyContent: 'center', zIndex: 1 },
  progressDotDone: { backgroundColor: '#D1FAE5', borderWidth: 1, borderColor: '#6EE7B7' },
  progressDotText: { color: '#64748B', fontSize: 13, fontWeight: '900' },
  progressDotTextDone: { color: '#047857' },
  progressLabel: { color: '#94A3B8', fontSize: 9, fontWeight: '700' },
  progressLabelDone: { color: '#047857' },
  progressLine: { position: 'absolute', height: 2, backgroundColor: '#E2E8F0', width: '75%', top: 12, right: '62%' },
  progressLineDone: { backgroundColor: '#6EE7B7' },
  closedState: { backgroundColor: '#F8FAFC', borderRadius: 10, padding: 9, alignItems: 'center' },
  closedStateText: { color: '#64748B', fontSize: 10, fontWeight: '800' },
  summaryRow: { flexDirection: 'row-reverse', gap: 8 },
  summaryCard: { flex: 1, alignItems: 'center', gap: 5, padding: 11, borderRadius: 14 },
  summaryNumber: { fontSize: 20, fontWeight: '800', color: OASIS.colors.ink },
  summaryLabel: { fontSize: 10, color: OASIS.colors.muted, fontWeight: '600', textAlign: 'center' },
  tabRow: { flexDirection: 'row-reverse', gap: 8, backgroundColor: OASIS.colors.surface, borderRadius: 14, padding: 5, borderWidth: 1, borderColor: OASIS.colors.line },
  tab: { flex: 1, flexDirection: 'row-reverse', alignItems: 'center', justifyContent: 'center', gap: 7, padding: 11, borderRadius: 11 },
  activeTab: { backgroundColor: OASIS.colors.primary },
  tabLabel: { fontSize: 12, color: OASIS.colors.primary, fontWeight: '700' },
  activeTabLabel: { color: '#fff' },
  countBadge: { minWidth: 18, height: 18, borderRadius: 9, backgroundColor: '#F59E0B', alignItems: 'center', justifyContent: 'center', paddingHorizontal: 4 },
  countBadgeText: { color: '#fff', fontSize: 10, fontWeight: '800' },
  loading: { padding: 40, alignItems: 'center', gap: 10 },
  muted: { fontSize: 11, color: OASIS.colors.muted, lineHeight: 18, textAlign: 'right' },
  empty: { padding: 22, alignItems: 'center', gap: 10, borderRadius: 16 },
  emptyTitle: { fontSize: 15, fontWeight: '800', color: OASIS.colors.ink },
  itemCard: { padding: 14, borderRadius: 16, gap: 10 },
  itemTop: { flexDirection: 'row-reverse', alignItems: 'flex-start', justifyContent: 'space-between', gap: 8 },
  itemTitle: { fontSize: 14, color: OASIS.colors.ink, fontWeight: '800', textAlign: 'right' },
  statusPill: { borderRadius: 20, paddingHorizontal: 9, paddingVertical: 5 },
  statusText: { fontSize: 10, fontWeight: '800' },
  detailRow: { flexDirection: 'row-reverse', alignItems: 'center', gap: 6 },
  detailText: { flex: 1, fontSize: 11, color: OASIS.colors.ink, textAlign: 'right' },
  actionRow: { flexDirection: 'row-reverse', gap: 8, marginTop: 3 },
  primaryButton: { flex: 1, minHeight: 38, flexDirection: 'row-reverse', alignItems: 'center', justifyContent: 'center', gap: 6, paddingHorizontal: 10, paddingVertical: 9, backgroundColor: OASIS.colors.primary, borderRadius: 11 },
  buttonText: { color: '#fff', fontSize: 11, fontWeight: '800' },
  secondaryButton: { flex: 1, minHeight: 36, flexDirection: 'row-reverse', alignItems: 'center', justifyContent: 'center', gap: 6, paddingHorizontal: 9, paddingVertical: 8, backgroundColor: OASIS.colors.soft, borderRadius: 10 },
  secondaryText: { color: OASIS.colors.primary, fontSize: 11, fontWeight: '700' },
  cancelText: { color: '#B91C1C', fontSize: 11, fontWeight: '700' },
  passengerRow: { borderTopWidth: 1, borderTopColor: OASIS.colors.line, paddingTop: 10, gap: 8 },
  passengerInfo: { flexDirection: 'row-reverse', alignItems: 'center', gap: 8 },
  avatar: { width: 30, height: 30, borderRadius: 15, backgroundColor: OASIS.colors.soft, alignItems: 'center', justifyContent: 'center' },
  passengerName: { fontSize: 12, color: OASIS.colors.ink, fontWeight: '700', textAlign: 'right' },
  refreshButton: { flexDirection: 'row-reverse', alignItems: 'center', justifyContent: 'center', gap: 7, padding: 10 },
  footnote: { fontSize: 10, color: OASIS.colors.muted, lineHeight: 17, textAlign: 'center', paddingHorizontal: 8 },
  safetyAction: { flexDirection: 'row-reverse', alignItems: 'center', gap: 8, backgroundColor: '#F0FDF4', borderColor: '#BBF7D0', borderWidth: 1, borderRadius: 12, padding: 10 },
  safetyActionTitle: { color: OASIS.colors.ink, fontSize: 11, fontWeight: '800', textAlign: 'right' },
  timeline: { backgroundColor: '#F8FAFC', borderRadius: 11, padding: 10, gap: 7 },
  timelineHeading: { flexDirection: 'row-reverse', alignItems: 'center', gap: 6 },
  timelineTitle: { color: OASIS.colors.ink, fontSize: 10, fontWeight: '800' },
  timelineRow: { flexDirection: 'row-reverse', alignItems: 'center', gap: 7 },
  timelineDot: { width: 6, height: 6, borderRadius: 3, backgroundColor: OASIS.colors.primary },
  timelineText: { flex: 1, color: OASIS.colors.ink, fontSize: 10, textAlign: 'right' },
  timelineTime: { color: OASIS.colors.muted, fontSize: 9 },
  delayNotice: { flexDirection: 'row-reverse', alignItems: 'center', gap: 7, backgroundColor: '#FFFBEB', borderColor: '#FDE68A', borderWidth: 1, padding: 9, borderRadius: 10 },
  delayNoticeText: { flex: 1, color: '#92400E', fontSize: 10, lineHeight: 16, textAlign: 'right' },
  modalBackdrop: { flex: 1, backgroundColor: 'rgba(15,23,42,0.55)', justifyContent: 'center', alignItems: 'center', padding: 22 },
  modalCard: { width: '100%', maxWidth: 390, backgroundColor: '#FFFFFF', borderRadius: 22, padding: 20, gap: 12, alignItems: 'center' },
  modalIcon: { width: 52, height: 52, borderRadius: 17, backgroundColor: '#D1FAE5', alignItems: 'center', justifyContent: 'center' },
  modalTitle: { color: OASIS.colors.ink, fontSize: 17, fontWeight: '900', textAlign: 'center' },
  modalHint: { color: OASIS.colors.muted, fontSize: 11, lineHeight: 18, textAlign: 'center' },
  safetyCode: { color: '#064E3B', fontSize: 28, fontWeight: '900', letterSpacing: 5, backgroundColor: '#ECFDF5', borderRadius: 13, paddingHorizontal: 18, paddingVertical: 12, overflow: 'hidden' },
  codeInput: { width: '100%', backgroundColor: '#F8FAFC', borderWidth: 1, borderColor: OASIS.colors.line, borderRadius: 12, padding: 14, fontSize: 22, fontWeight: '900', letterSpacing: 5, color: OASIS.colors.ink },
});
