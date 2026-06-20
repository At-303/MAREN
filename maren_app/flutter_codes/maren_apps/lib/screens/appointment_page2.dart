import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppointmentPage2 extends StatefulWidget {
  final String userName;
  final String patientId;
  final String type;

  const AppointmentPage2({
    super.key,
    required this.userName,
    required this.patientId,
    required this.type,
  });

  @override
  State<AppointmentPage2> createState() => _AppointmentPage2State();
}

class _AppointmentPage2State extends State<AppointmentPage2> {
  final supabase = Supabase.instance.client;

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _selectedTime;
  List<String> _availableTimes = [];
  bool _isLoading = false;

  Future<void> _onDaySelected(DateTime day, DateTime focusedDay) async {
    // منع اختيار أيام في الماضي
    final today = DateTime.now();
    final isPast = day.isBefore(DateTime(today.year, today.month, today.day));
    if (isPast) return;

    setState(() {
      _focusedDay = focusedDay;
      _selectedDay = day;
      _selectedTime = null;
      _availableTimes = [];
    });

    await _fetchAvailableTimes(day);
  }

  Future<void> _fetchAvailableTimes(DateTime day) async {
    setState(() => _isLoading = true);

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(day);
      // اسم اليوم بالإنجليزي مثل "Monday"
      final dayName = DateFormat('EEEE').format(day);

      // جلب المواعيد المتاحة حسب النوع واليوم
      final availability = await supabase
          .from('availability')
          .select('time')
          .eq('type', widget.type)
          .eq('day_of_week', dayName);

      // جلب المواعيد المحجوزة في نفس اليوم
      final booked = await supabase
          .from('Appointments')
          .select('date')
          .gte('date', '$dateStr 00:00:00')
          .lte('date', '$dateStr 23:59:59');

      if (!mounted) return;

      // تحويل المواعيد المحجوزة إلى صيغة HH:mm للمقارنة
      final bookedTimes = booked.map<String>((e) {
        final dt = DateTime.parse(e['date']);
        return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }).toSet();

      // فلترة المواعيد المتاحة وإزالة المحجوزة
      final filtered = availability
          .where((e) {
            // الوقت في قاعدة البيانات بصيغة HH:mm
            final timeStr = e['time'].toString().substring(0, 5);
            return !bookedTimes.contains(timeStr);
          })
          .map<String>((e) {
            // تحويل HH:mm إلى صيغة 12 ساعة للعرض
            final parts = e['time'].toString().split(':');
            final hour = int.parse(parts[0]);
            final minute = parts[1].substring(0, 2);
            final period = hour >= 12 ? 'PM' : 'AM';
            final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
            return '${displayHour.toString().padLeft(2, '0')}:$minute $period';
          })
          .toList();

      setState(() => _availableTimes = filtered);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading times: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveAppointment() async {
    if (_selectedDay == null || _selectedTime == null) return;

    try {
      // تحويل الوقت من 12 ساعة إلى DateTime
      final timeParts = _selectedTime!.split(' ');
      final hourMinute = timeParts[0].split(':');
      int hour = int.parse(hourMinute[0]);
      final int minute = int.parse(hourMinute[1]);
      final String period = timeParts[1];

      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;

      final fullDateTime = DateTime(
        _selectedDay!.year,
        _selectedDay!.month,
        _selectedDay!.day,
        hour,
        minute,
      );

      await supabase.from('Appointments').insert({
        'patient_id': widget.patientId,
        'type': widget.type,
        'date': fullDateTime.toIso8601String(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Appointment confirmed for ${DateFormat('d MMM').format(_selectedDay!)} at ${_selectedTime!}',
          ),
          backgroundColor: AppColors.primary,
        ),
      );

      // تحديث القائمة بعد الحجز
      await _fetchAvailableTimes(_selectedDay!);
      setState(() => _selectedTime = null);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to book appointment: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Row(
          children: [
            Icon(Icons.folder_open, color: Colors.black, size: 28),
            SizedBox(width: 8),
            Text("Patient file", style: AppTextStyles.h1),
          ],
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
        centerTitle: false,
        titleSpacing: 0,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              const SizedBox(height: 30),
              _buildCalendar(),
              const SizedBox(height: 25),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text("Available times:", style: AppTextStyles.h2),
              ),
              const SizedBox(height: 15),
              _buildAvailableTimes(),
              const SizedBox(height: 30),
              if (_selectedDay != null && _selectedTime != null)
                _buildConfirmationSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarHeader() {
    final monthText = DateFormat('MMMM yyyy').format(_focusedDay);
    const daysOfWeek = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];

    return Container(
      padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
      decoration: const BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () {
                    setState(() {
                      _focusedDay = DateTime(
                        _focusedDay.year,
                        _focusedDay.month - 1,
                        _focusedDay.day,
                      );
                    });
                  },
                ),
                Text(monthText, style: AppTextStyles.h1),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () {
                    setState(() {
                      _focusedDay = DateTime(
                        _focusedDay.year,
                        _focusedDay.month + 1,
                        _focusedDay.day,
                      );
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: daysOfWeek
                  .map(
                    (day) => Text(
                      day,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            spreadRadius: 1,
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          _buildCalendarHeader(),
          TableCalendar(
            locale: "en_US",
            rowHeight: 43,
            headerVisible: false,
            daysOfWeekVisible: false,
            availableGestures: AvailableGestures.all,
            selectedDayPredicate: (day) =>
                _selectedDay != null && isSameDay(day, _selectedDay!),
            focusedDay: _focusedDay,
            firstDay: DateTime.now(),
            lastDay: DateTime.utc(2060, 12, 31),
            onDaySelected: _onDaySelected,
            onPageChanged: (focusedDay) {
              if (_focusedDay.month != focusedDay.month) {
                setState(() => _focusedDay = focusedDay);
              }
            },
            calendarStyle: CalendarStyle(
              // تعتيم أيام الماضي
              outsideDaysVisible: false,
              disabledTextStyle: const TextStyle(color: Colors.black26),
              selectedDecoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              selectedTextStyle: const TextStyle(color: AppColors.textBlack),
              todayDecoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.4),
                shape: BoxShape.circle,
              ),
              cellMargin: const EdgeInsets.all(4.0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailableTimes() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_selectedDay == null) {
      return const SizedBox();
    }

    if (_availableTimes.isEmpty) {
      return const SizedBox();
    }
    return Wrap(
      spacing: 12.0,
      runSpacing: 12.0,
      children: _availableTimes.map((time) {
        final isSelected = _selectedTime == time;
        return GestureDetector(
          onTap: () => setState(() => _selectedTime = time),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : const Color(0xffEAEAEA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              time,
              style: TextStyle(
                color: isSelected ? Colors.black87 : Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildConfirmationSection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              decoration: BoxDecoration(
                color: const Color(0xFFE1F0F4),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                children: [
                  Text(
                    DateFormat('d MMMM yyyy').format(_selectedDay!),
                    style: AppTextStyles.h2,
                  ),
                  const SizedBox(width: 15),
                  Text(_selectedTime!, style: AppTextStyles.h2),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        ElevatedButton(
          onPressed: _saveAppointment,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            elevation: 2,
          ),
          child: const Text(
            "Confirm",
            style: TextStyle(
              fontSize: 18,
              color: Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
