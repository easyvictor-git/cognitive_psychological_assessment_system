// ==========================================
// 图标颜色选择对话框
// ==========================================
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class IconMapper {
  // 图标名称到 IconData 的映射表
  static const Map<String, IconData> _iconMap = {
    // 预设综合评估图标
    'heart_circle_fill': CupertinoIcons.heart_circle_fill,
    'person_2_square_stack_fill': CupertinoIcons.person_2_square_stack_fill,
    'person_solid': CupertinoIcons.person_solid,

    // 📊 数据类
    'assessment': Icons.assessment,
    'analytics': Icons.analytics,
    'bar_chart': Icons.bar_chart,
    'pie_chart': Icons.pie_chart,
    'timeline': Icons.timeline,
    'show_chart': Icons.show_chart,
    'bubble_chart': Icons.bubble_chart,
    'scatter_plot': Icons.scatter_plot,
    'area_chart': Icons.area_chart,
    'stacked_bar_chart': Icons.stacked_bar_chart,
    'insert_chart': Icons.insert_chart,
    'poll': Icons.poll,
    'equalizer': Icons.equalizer,
    'graphic_eq': Icons.graphic_eq,
    'stacked_line_chart': Icons.stacked_line_chart,
    'radar': Icons.radar,
    'donut_large': Icons.donut_large,
    'donut_small': Icons.donut_small,
    'leaderboard': Icons.leaderboard,
    'data_usage': Icons.data_usage,

    // 🧠 心理类
    'psychology': Icons.psychology,
    'psychology_alt': Icons.psychology_alt,
    'science': Icons.science,
    'monitor_heart': Icons.monitor_heart,
    'favorite': Icons.favorite,
    'heart_broken': Icons.heart_broken,
    'medical_services': Icons.medical_services,
    'health_and_safety': Icons.health_and_safety,
    'spa': Icons.spa,
    'self_improvement': Icons.self_improvement,
    'mediation': Icons.mediation,
    'balance': Icons.balance,
    'auto_awesome': Icons.auto_awesome,
    'stars': Icons.stars,
    'emoji_events': Icons.emoji_events,
    'workspace_premium': Icons.workspace_premium,
    'school': Icons.school,
    'mood': Icons.mood,
    'sentiment_satisfied': Icons.sentiment_satisfied,

    // 📚 文档类
    'menu_book': Icons.menu_book,
    'library_books': Icons.library_books,
    'book': Icons.book,
    'newspaper': Icons.newspaper,
    'article': Icons.article,
    'note_alt': Icons.note_alt,
    'description': Icons.description,
    'list_alt': Icons.list_alt,
    'format_list_bulleted': Icons.format_list_bulleted,
    'checklist': Icons.checklist,
    'task': Icons.task,
    'assignment': Icons.assignment,
    'fact_check': Icons.fact_check,
    'rule': Icons.rule,
    'sort': Icons.sort,
    'filter_list': Icons.filter_list,
    'tune': Icons.tune,

    // 🎮 游戏类
    'sports_esports': Icons.sports_esports,
    'gamepad': Icons.gamepad,
    'sports': Icons.sports,
    'directions_run': Icons.directions_run,
    'accessibility_new': Icons.accessibility_new,
    'face_4': Icons.face_4,
    'emoji_people': Icons.emoji_people,
    'groups': Icons.groups,
    'people': Icons.people,
    'person': Icons.person,
    'celebration': Icons.celebration,
    'sports_basketball': Icons.sports_basketball,
    'sports_football': Icons.sports_football,
    'sports_soccer': Icons.sports_soccer,
    'sports_tennis': Icons.sports_tennis,
    'sports_volleyball': Icons.sports_volleyball,
    'sports_gymnastics': Icons.sports_gymnastics,
    'sports_martial_arts': Icons.sports_martial_arts,
    'ice_skating': Icons.ice_skating,
    'skateboarding': Icons.skateboarding,

    // ⚙️ 工具类
    'settings': Icons.settings,
    'settings_applications': Icons.settings_applications,
    'build': Icons.build,
    'construction': Icons.construction,
    'handyman': Icons.handyman,
    'factory': Icons.factory,
    'precision_manufacturing': Icons.precision_manufacturing,
    'engineering': Icons.engineering,
    'biotech': Icons.biotech,
    'grade': Icons.grade,
    'calculate': Icons.calculate,
    'functions': Icons.functions,
    'integration_instructions': Icons.integration_instructions,
    'schema': Icons.schema,
    'add_chart': Icons.add_chart,
    'layers': Icons.layers,
    'view_in_ar': Icons.view_in_ar,
    'threed_rotation': Icons.threed_rotation,

    // 🎨 创意类
    'auto_awesome_motion': Icons.auto_awesome_motion,
    'brush': Icons.brush,
    'palette': Icons.palette,
    'color_lens': Icons.color_lens,
    'gesture': Icons.gesture,
    'gradient': Icons.gradient,
    'wb_sunny': Icons.wb_sunny,
    'wb_twilight': Icons.wb_twilight,
    'wb_incandescent': Icons.wb_incandescent,
    'style': Icons.style,
    'design_services': Icons.design_services,
    'draw': Icons.draw,
    'architecture': Icons.architecture,
    'art_track': Icons.art_track,
    'museum': Icons.museum,
    'theater_comedy': Icons.theater_comedy,
    'movie': Icons.movie,
    'music_note': Icons.music_note,
    'audiotrack': Icons.audiotrack,

    // 💡 学习类
    'lightbulb': Icons.lightbulb,
    'lightbulb_outline': Icons.lightbulb_outline,
    'wysiwyg': Icons.wysiwyg,
    'view_quilt': Icons.view_quilt,
    'view_comfy': Icons.view_comfy,
    'view_compact': Icons.view_compact,
    'table_view': Icons.table_view,
    'grid_view': Icons.grid_view,
    'view_list': Icons.view_list,
    'view_module': Icons.view_module,
    'view_agenda': Icons.view_agenda,
    'view_carousel': Icons.view_carousel,
    'view_column': Icons.view_column,
    'view_day': Icons.view_day,
    'view_headline': Icons.view_headline,
    'view_stream': Icons.view_stream,
    'view_week': Icons.view_week,
    'window': Icons.window,

    // 🌐 通用类
    'home': Icons.home,
    'home_work': Icons.home_work,
    'business': Icons.business,
    'storefront': Icons.storefront,
    'apartment': Icons.apartment,
    'house': Icons.house,
    'cabin': Icons.cabin,
    'chalet': Icons.chalet,
    'villa': Icons.villa,
    'other_houses': Icons.other_houses,
    'star': Icons.star,
    'star_border': Icons.star_border,
    'star_half': Icons.star_half,
    'favorite_border': Icons.favorite_border,
    'thumb_up': Icons.thumb_up,
    'thumb_down': Icons.thumb_down,
    'share': Icons.share,
    'bookmark': Icons.bookmark,
    'bookmark_border': Icons.bookmark_border,
  };

  // 反向映射：IconData 到名称（用于显示）
  static final Map<String, String> _reverseMap = {};

  // 初始化反向映射
  static void _initReverseMap() {
    if (_reverseMap.isEmpty) {
      _iconMap.forEach((name, icon) {
        _reverseMap[icon.toString()] = name;
      });
    }
  }

  // 通过名称获取 IconData
  static IconData fromName(String name) {
    return _iconMap[name] ?? Icons.help_outline;
  }

  // 通过 IconData 获取名称
  static String toName(IconData icon) {
    _initReverseMap();
    return _reverseMap[icon.toString()] ?? 'help_outline';
  }

  // 获取所有图标名称列表（用于搜索）
  static List<String> getAllIconNames() {
    return _iconMap.keys.toList();
  }

  // 获取所有图标列表
  static List<IconData> getAllIcons() {
    return _iconMap.values.toList();
  }

  // 检查图标是否存在
  static bool exists(String name) {
    return _iconMap.containsKey(name);
  }

  // 获取分类的图标映射（用于分组显示）
  static Map<String, List<IconData>> getCategoryIcons(
      Map<String, List<IconData>> categories) {
    return categories;
  }
}

class IconColorPickerDialog extends StatefulWidget {
  final IconData currentIcon;
  final Color currentColor;
  final Function(IconData, Color) onConfirm;

  const IconColorPickerDialog({
    super.key,
    required this.currentIcon,
    required this.currentColor,
    required this.onConfirm,
  });

  @override
  State<IconColorPickerDialog> createState() => _IconColorPickerDialogState();
}

class _IconColorPickerDialogState extends State<IconColorPickerDialog> {
  late IconData _selectedIcon;
  late Color _selectedColor;
  String _searchKeyword = '';

  // ==========================================
  // 丰富的图标库（按分类）
  // ==========================================
  static const Map<String, List<IconData>> _iconCategories = {
    '📊 数据': [
      Icons.assessment,
      Icons.analytics,
      Icons.bar_chart,
      Icons.pie_chart,
      Icons.timeline,
      Icons.show_chart,
      Icons.bubble_chart,
      Icons.scatter_plot,
      Icons.area_chart,
      Icons.stacked_bar_chart,
      Icons.insert_chart,
      Icons.poll,
      Icons.equalizer,
      Icons.graphic_eq,
      Icons.stacked_line_chart,
      Icons.radar,
      Icons.donut_large,
      Icons.donut_small,
      Icons.leaderboard,
      Icons.data_usage,
    ],
    '🧠 心理': [
      Icons.psychology,
      Icons.psychology_alt,
      Icons.science,
      Icons.monitor_heart,
      Icons.favorite,
      Icons.heart_broken,
      Icons.medical_services,
      Icons.health_and_safety,
      Icons.spa,
      Icons.self_improvement,
      Icons.mediation,
      Icons.balance,
      Icons.auto_awesome,
      Icons.stars,
      Icons.emoji_events,
      Icons.workspace_premium,
      Icons.school,
      Icons.health_and_safety,
      Icons.mood,
      Icons.sentiment_satisfied,
    ],
    '📚 文档': [
      Icons.menu_book,
      Icons.library_books,
      Icons.book,
      Icons.newspaper,
      Icons.article,
      Icons.note_alt,
      Icons.description,
      Icons.list_alt,
      Icons.format_list_bulleted,
      Icons.checklist,
      Icons.task,
      Icons.assignment,
      Icons.fact_check,
      Icons.rule,
      Icons.sort,
      Icons.filter_list,
      Icons.tune,
      Icons.settings,
      Icons.build,
      Icons.dashboard,
    ],
    '🎮 游戏': [
      Icons.sports_esports,
      Icons.gamepad,
      Icons.sports,
      Icons.directions_run,
      Icons.accessibility_new,
      Icons.face_4,
      Icons.emoji_people,
      Icons.groups,
      Icons.people,
      Icons.person,
      Icons.celebration,
      Icons.sports_basketball,
      Icons.sports_football,
      Icons.sports_soccer,
      Icons.sports_tennis,
      Icons.sports_volleyball,
      Icons.sports_gymnastics,
      Icons.sports_martial_arts,
      Icons.ice_skating,
      Icons.skateboarding,
    ],
    '⚙️ 工具': [
      Icons.settings,
      Icons.settings_applications,
      Icons.build,
      Icons.construction,
      Icons.handyman,
      Icons.factory,
      Icons.precision_manufacturing,
      Icons.engineering,
      Icons.science,
      Icons.biotech,
      Icons.grade,
      Icons.calculate,
      Icons.functions,
      Icons.integration_instructions,
      Icons.schema,
      Icons.add_chart,
      Icons.area_chart,
      Icons.layers,
      Icons.view_in_ar,
      Icons.threed_rotation,
    ],
    '🎨 创意': [
      Icons.auto_awesome,
      Icons.auto_awesome_motion,
      Icons.brush,
      Icons.palette,
      Icons.color_lens,
      Icons.gesture,
      Icons.gradient,
      Icons.wb_sunny,
      Icons.wb_twilight,
      Icons.wb_incandescent,
      Icons.style,
      Icons.design_services,
      Icons.draw,
      Icons.architecture,
      Icons.art_track,
      Icons.museum,
      Icons.theater_comedy,
      Icons.movie,
      Icons.music_note,
      Icons.audiotrack,
    ],
    '💡 学习': [
      Icons.school,
      Icons.menu_book,
      Icons.lightbulb,
      Icons.lightbulb_outline,
      Icons.wysiwyg,
      Icons.view_quilt,
      Icons.view_comfy,
      Icons.view_compact,
      Icons.table_view,
      Icons.grid_view,
      Icons.view_list,
      Icons.view_module,
      Icons.view_agenda,
      Icons.view_carousel,
      Icons.view_column,
      Icons.view_day,
      Icons.view_headline,
      Icons.view_stream,
      Icons.view_week,
      Icons.window,
    ],
    '🌐 通用': [
      Icons.home,
      Icons.home_work,
      Icons.business,
      Icons.storefront,
      Icons.apartment,
      Icons.house,
      Icons.cabin,
      Icons.chalet,
      Icons.villa,
      Icons.other_houses,
      Icons.star,
      Icons.star_border,
      Icons.star_half,
      Icons.favorite,
      Icons.favorite_border,
      Icons.thumb_up,
      Icons.thumb_down,
      Icons.share,
      Icons.bookmark,
      Icons.bookmark_border,
    ],
  };

  // ==========================================
  // 丰富的颜色库（100种颜色）
  // ==========================================
  static const List<Color> _colorPalette = [
    // Reds
    Colors.red,
    Color(0xFFE53935),
    Color(0xFFD32F2F),
    Color(0xFFC62828),
    Color(0xFFB71C1C),
    Color(0xFFEF5350),
    Color(0xFFE57373),
    Color(0xFFEF9A9A),
    // Pinks
    Colors.pink,
    Color(0xFFD81B60),
    Color(0xFFC2185B),
    Color(0xFFAD1457),
    Color(0xFF880E4F),
    Color(0xFFEC407A),
    Color(0xFFF06292),
    Color(0xFFF48FB1),
    // Purples
    Colors.purple,
    Color(0xFF8E24AA),
    Color(0xFF7B1FA2),
    Color(0xFF6A1B9A),
    Color(0xFF4A148C),
    Color(0xFFAB47BC),
    Color(0xFFCE93D8),
    Color(0xFFE1BEE7),
    // Deep Purples
    Colors.deepPurple,
    Color(0xFF5E35B1),
    Color(0xFF512DA8),
    Color(0xFF4527A0),
    Color(0xFF311B92),
    Color(0xFF7E57C2),
    Color(0xFFB39DDB),
    Color(0xFFD1C4E9),
    // Indigos
    Colors.indigo,
    Color(0xFF3949AB),
    Color(0xFF303F9F),
    Color(0xFF283593),
    Color(0xFF1A237E),
    Color(0xFF5C6BC0),
    Color(0xFF9FA8DA),
    Color(0xFFC5CAE9),
    // Blues
    Colors.blue,
    Color(0xFF1E88E5),
    Color(0xFF1976D2),
    Color(0xFF1565C0),
    Color(0xFF0D47A1),
    Color(0xFF42A5F5),
    Color(0xFF64B5F6),
    Color(0xFF90CAF9),
    // Light Blues
    Colors.lightBlue,
    Color(0xFF039BE5),
    Color(0xFF0288D1),
    Color(0xFF0277BD),
    Color(0xFF01579B),
    Color(0xFF29B6F6),
    Color(0xFF4FC3F7),
    Color(0xFF81D4FA),
    // Cyans
    Colors.cyan,
    Color(0xFF00ACC1),
    Color(0xFF0097A7),
    Color(0xFF00838F),
    Color(0xFF006064),
    Color(0xFF26C6DA),
    Color(0xFF4DD0E1),
    Color(0xFF80DEEA),
    // Teals
    Colors.teal,
    Color(0xFF00897B),
    Color(0xFF00796B),
    Color(0xFF00695C),
    Color(0xFF004D40),
    Color(0xFF26A69A),
    Color(0xFF4DB6AC),
    Color(0xFF80CBC4),
    // Greens
    Colors.green,
    Color(0xFF43A047),
    Color(0xFF388E3C),
    Color(0xFF2E7D32),
    Color(0xFF1B5E20),
    Color(0xFF66BB6A),
    Color(0xFF81C784),
    Color(0xFFA5D6A7),
    // Light Greens
    Colors.lightGreen,
    Color(0xFF7CB342),
    Color(0xFF689F38),
    Color(0xFF558B2F),
    Color(0xFF33691E),
    Color(0xFF9CCC65),
    Color(0xFFAED581),
    Color(0xFFC5E1A5),
    // Limes
    Colors.lime,
    Color(0xFFC0CA33),
    Color(0xFFAFB42B),
    Color(0xFF9E9D24),
    Color(0xFF827717),
    Color(0xFFD4E157),
    Color(0xFFE6EE9C),
    Color(0xFFF0F4C3),
    // Yellows
    Colors.yellow,
    Color(0xFFFDD835),
    Color(0xFFFBC02D),
    Color(0xFFF9A825),
    Color(0xFFF57F17),
    Color(0xFFFEEB3B),
    Color(0xFFFFEE58),
    Color(0xFFFFF176),
    // Ambers
    Colors.amber,
    Color(0xFFFFB300),
    Color(0xFFFFA000),
    Color(0xFFFF8F00),
    Color(0xFFFF6F00),
    Color(0xFFFFCA28),
    Color(0xFFFFD54F),
    Color(0xFFFFE082),
    // Oranges
    Colors.orange,
    Color(0xFFFB8C00),
    Color(0xFFF57C00),
    Color(0xFFE65100),
    Color(0xFFE64A19),
    Color(0xFFFFA726),
    Color(0xFFFFB74D),
    Color(0xFFFFCC80),
    // Deep Oranges
    Colors.deepOrange,
    Color(0xFFF4511E),
    Color(0xFFE64A19),
    Color(0xFFD84315),
    Color(0xFFBF360C),
    Color(0xFFFF7043),
    Color(0xFFFF8A65),
    Color(0xFFFFAB91),
    // Browns
    Colors.brown,
    Color(0xFF6D4C41),
    Color(0xFF5D4037),
    Color(0xFF4E342E),
    Color(0xFF3E2723),
    Color(0xFF8D6E63),
    Color(0xFFA1887F),
    Color(0xFFD7CCC8),
    // Greys
    Colors.grey,
    Color(0xFF616161),
    Color(0xFF424242),
    Color(0xFF212121),
    Color(0xFF9E9E9E),
    Color(0xFFBDBDBD),
    Color(0xFFE0E0E0),
    Color(0xFFEEEEEE),
    // Blue Greys
    Colors.blueGrey,
    Color(0xFF546E7A),
    Color(0xFF455A64),
    Color(0xFF37474F),
    Color(0xFF263238),
    Color(0xFF78909C),
    Color(0xFF90A4AE),
    Color(0xFFB0BEC5),
    // Special
    Color(0xFFFF6B6B),
    Color(0xFFFFB74D),
    Color(0xFFFFD93D),
    Color(0xFF6BCB77),
    Color(0xFF4D96FF),
    Color(0xFF6C63FF),
    Color(0xFFFF6B9D),
    Color(0xFF00D2FF),
  ];

  // 获取所有图标（扁平化）
  List<IconData> get _allIcons {
    return _iconCategories.values.expand((list) => list).toList();
  }

  // 获取过滤后的图标列表
  List<IconData> get _filteredIcons {
    if (_searchKeyword.isEmpty) return _allIcons;
    return _allIcons.where((icon) {
      // 通过图标名称搜索（这里简单处理，实际可以用IconData的name属性）
      final iconName = icon.toString().toLowerCase();
      return iconName.contains(_searchKeyword.toLowerCase());
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _selectedIcon = widget.currentIcon;
    _selectedColor = widget.currentColor;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 780,
        height: 560,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            // 标题栏
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '选择图标与颜色',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.grey.shade50,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 预览区
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: _selectedColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _selectedColor.withOpacity(0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _selectedColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      _selectedIcon,
                      size: 32,
                      color: _selectedColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 主体：左侧图标 + 右侧颜色
            Expanded(
              child: Row(
                children: [
                  // 左侧图标选择
                  Expanded(
                    flex: 7,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '图标库',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: GridView.builder(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 8,
                              crossAxisSpacing: 4,
                              mainAxisSpacing: 4,
                            ),
                            itemCount: _filteredIcons.length,
                            itemBuilder: (context, index) {
                              final icon = _filteredIcons[index];
                              final isSelected = icon == _selectedIcon;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedIcon = icon;
                                  });
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? _selectedColor.withOpacity(0.15)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isSelected ? _selectedColor : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  child: Icon(
                                    icon,
                                    size: 22,
                                    color: isSelected ? _selectedColor : Colors.grey.shade600,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 16),

                  // 右侧颜色选择
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '颜色板',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: _colorPalette.map((color) {
                                final isSelected = color.value == _selectedColor.value;
                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedColor = color;
                                    });
                                  },
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected ? Colors.black : Colors.white,
                                        width: 3,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.08),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: isSelected
                                        ? Icon(
                                      _selectedIcon,
                                      color: color.computeLuminance() > 0.5
                                          ? Colors.black
                                          : Colors.white,
                                      size: 14,
                                    )
                                        : null,
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 底部按钮
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('取消'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    widget.onConfirm(_selectedIcon, _selectedColor);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _selectedColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('确认选择'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
