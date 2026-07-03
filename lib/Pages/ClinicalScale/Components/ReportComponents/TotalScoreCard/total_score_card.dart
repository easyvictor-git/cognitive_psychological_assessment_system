import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/Components/ReportComponents/GlassCard/glass_card.dart';
import 'package:flutter/material.dart';

class TotalScoreCard extends StatelessWidget {
  const TotalScoreCard({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultData,
  });

  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;

  @override
  Widget build(BuildContext context) {
    final Color themeColor = resultData['color'];
    final String level = resultData['level'];

    return GlassCard(
      padding: 20,
      child: Column(
        children: [
          Text(
            "总得分",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 20),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: CircularProgressIndicator(
                  value: score / maxScore,
                  strokeWidth: 12,
                  backgroundColor: Colors.grey[100],
                  valueColor: AlwaysStoppedAnimation<Color>(themeColor),
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "$score",
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: themeColor,
                      height: 1.0,
                    ),
                  ),
                  Text(
                    "/$maxScore",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: level.isNotEmpty ? themeColor : Colors.transparent,
              borderRadius: BorderRadius.circular(50),
            ),
            child: Text(
              level,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
