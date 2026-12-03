"
I lay out the edges of a level as a dendrogram: every leaf is on the last level, leaves follow one another in the order of a depth-first walk, and each parent is centered over its first and last child. I share the parameters, orientations and spanning forest of `LmTreeLayout` and only change how nodes are spread along the levels.

```
                 [r]                  every leaf on the last
           +------+------+            level, in depth-first
          [a]           [b]           order; a parent centered
        +--+--+          |            over its first and last
       [x]   [y]        [z]           child (a dendrogram)
        |     |          |
       [1]   [2]        [3]
```

## Examples

```
LmClusterTreeLayout exampleCollectionHierarchy.
LmClusterTreeLayout exampleNotATree
```

`LmBlocGraphBuilder exampleClusterTree` and `LmBlocGraphBuilder exampleClusterTreeLeftRightLarge` (package `Laymina-Bloc`) show the drawings.

## Design Rationale

- **Leaves on one level, side by side.** Leaves are not packed under their parents by contours as in `LmTreeLayout`: they follow one another `horizontalGap` apart, so the order of the leaves reads along a single line.
- **Wide parents push their subtree.** A parent wider than the span of its children could reach the node before it on its level; its whole subtree then moves right. This only ever happens to the rightmost subtree laid out so far, so nothing else moves.

## Usage

Created by users (`LmClusterTreeLayout new orientation: #leftRight`) and used as `LmTreeLayout`; `place:` creates an `LmClusterTreeLayoutRun` per level.

## Implementation Notes

The computation of `LmClusterTreeLayoutRun`, for one level:

1. **Forest** (`buildForest`): the spanning forest of `LmSpanningForest`; every leaf then moves to the last depth, and each depth is as thick as its thickest node.
2. **Breadth, in walk order** (`lay:`): a leaf starts at the cursor, which then advances by its breadth plus `horizontalGap`. A parent is laid out after its children, centered between the centers of its first and last child. When it would start closer than `horizontalGap` to the last node of its depth (`startAfterDepthOf:`), its descendants, the ends of their depths and the cursor all move right by the difference (`shift:by:`).
3. **Positions** (`placementFrom:`, inherited): depths become levels `verticalGap` apart and `orientation` maps breadth and depth to x and y.

Costs: linear in the number of nodes, plus the shifts, each touching one subtree.

## Invariants and Assumptions

- All leaves are on the last level; nodes of a level never overlap and are at least `horizontalGap` apart.
"
Class {
	#name : 'LmClusterTreeLayout',
	#superclass : 'LmTreeLayout',
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmClusterTreeLayout class >> description [

	^ 'Draws the edges as a dendrogram: every leaf is on the last level, leaves follow one another in the order of a depth-first walk, and each parent is centered over its first and last child. A graph that is not a tree is cut into a spanning forest. The orientation puts the roots at the top, bottom, left or right.'
]

{ #category : 'describing' }
LmClusterTreeLayout class >> layoutName [

	^ 'Cluster tree'
]

{ #category : 'private' }
LmClusterTreeLayout >> runClass [

	^ LmClusterTreeLayoutRun
]
