import 'package:flutter/material.dart';

/// Lets search/header controls scroll out of the way when a phone keyboard opens.
class SearchPageLayout extends StatelessWidget {
  final EdgeInsets padding;
  final List<Widget> header;
  final Widget body;
  const SearchPageLayout({
    super.key,
    required this.padding,
    required this.header,
    required this.body,
  });

  @override
  Widget build(BuildContext context) => NestedScrollView(
    headerSliverBuilder: (context, innerScrolled) => [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          padding.left,
          padding.top,
          padding.right,
          0,
        ),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: header,
          ),
        ),
      ),
    ],
    body: Padding(
      padding: EdgeInsets.fromLTRB(
        padding.left,
        0,
        padding.right,
        padding.bottom,
      ),
      child: body,
    ),
  );
}
