import 'package:flutter/material.dart';

class TipCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color iconColor;
  final Color cardColor;
  final VoidCallback? onTap;
  final bool isRead;
  final String category;

  const TipCard({
    Key? key,
    required this.title,
    required this.description,
    required this.icon,
    this.iconColor = Colors.blue,
    this.cardColor = Colors.white,
    this.onTap,
    this.isRead = false,
    this.category = 'General',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8.0,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: isRead ? Colors.grey.shade300 : iconColor.withOpacity(0.3),
            width: 1.0,
          ),
        ),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8.0),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: 24.0,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Text(
                    category,
                    style: TextStyle(
                      color: iconColor,
                      fontSize: 10.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            Text(
              title,
              style: TextStyle(
                fontSize: 16.0,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                decoration: isRead ? TextDecoration.lineThrough : null,
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              description,
              style: TextStyle(
                fontSize: 14.0,
                color: Colors.grey.shade700,
                height: 1.4,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12.0),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (isRead)
                  Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 16.0,
                      ),
                      const SizedBox(width: 4.0),
                      Text(
                        'Read',
                        style: TextStyle(
                          fontSize: 12.0,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: iconColor,
                        size: 16.0,
                      ),
                      const SizedBox(width: 4.0),
                      Text(
                        'New tip',
                        style: TextStyle(
                          fontSize: 12.0,
                          color: iconColor,
                        ),
                      ),
                    ],
                  ),
                if (onTap != null)
                  Row(
                    children: [
                      Text(
                        'Learn more',
                        style: TextStyle(
                          fontSize: 12.0,
                          color: iconColor,
                        ),
                      ),
                      const SizedBox(width: 4.0),
                      Icon(
                        Icons.arrow_forward,
                        color: iconColor,
                        size: 16.0,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}