"
I lay out the edges of a level as a non-layered tidy tree (van der Ploeg): as in `LmTreeLayout`, a parent is centered over its children and neighbor subtrees are packed as close as their outlines allow, but levels are not aligned: each child starts `verticalGap` after its own parent along the depth, so a tall node pushes only its own subtree away from the roots. I share the parameters, orientations and spanning forest of `LmTreeLayout`; see its comment for them.

```
   layered (LmTreeLayout)         non-layered (me)
        [r]                             [r]
     +---+----+                     +---+----+
   [TALL]    [b]                  [TALL]    [b]
   [    ]                         [    ]     |
     |        |                     |       [d]  d follows its own parent,
    [c]      [d]                   [c]           not the depth of c
```

## Examples

```
LmNonLayeredTreeLayout exampleClassSizes
```

`LmBlocGraphBuilder exampleNonLayeredTree` and `LmBlocGraphBuilder exampleNonLayeredTreeLeftRightLarge` (package `Laymina-Bloc`) show the drawings.

## Design Rationale

- **Depth follows the parent.** When nodes have very different depths (a box as high as a class has methods), aligned levels are each as thick as their thickest node and leave long edges; here every edge spans exactly `verticalGap`.
- **Contours are bands of depth.** Nodes of one depth no longer share a row, so a contour cannot have one entry per level: it lists bands of depth, each with the extent the subtree covers there. A subtree slides next to its neighbor as far as their bands allow.
- **The gap belongs to the parent.** The band of a node includes `verticalGap` after it, so the bands of a contour follow one another without holes.
- **Same limits as `LmTreeLayout`.** Packing goes from left to right, without Walker's spreading.

## Usage

Created by users (`LmNonLayeredTreeLayout new orientation: #leftRight`) and used as `LmTreeLayout`; `place:` creates an `LmNonLayeredTreeLayoutRun` per level.

## Implementation Notes

`LmNonLayeredTreeLayoutRun` keeps the walk of `LmTreeLayoutRun` (forest, contours bottom-up, parents centered over their first and last child, offsets summed top-down) and changes:

1. **Bands** (`bandOf:`): from its own start, a node covers its depth plus `verticalGap`; its children start where it ends.
2. **Contours** (`leafContourOf:`, `contourOf:over:from:`): a contour is an ordered collection of `end -> (start @ end)` associations: the depth where a band ends, relative to the start of the subtree root, and the extent the subtree covers along the breadth in that band. A parent's contour is its own band followed by the merged contour of its children, moved down by its band.
3. **Packing** (`pack:`): two contours are walked together band by band (`bandsOf:and:do:`). A sibling is shifted by the largest overlap plus `horizontalGap` over the bands both cover (`offsetOf:after:`); the merged contour takes the union of both extents where both cover a band, then the bands of the deeper contour (`merge:with:`).
4. **Positions** (`placementFrom:`): a root starts at depth 0, a child at the end of its parent's band.

Costs: a contour has at most one band per node of its subtree and packing walks both contours, so a layout is quadratic in the number of nodes in the worst case. van der Ploeg reaches linear time with threaded contours; I keep the simpler walk.

References: A. van der Ploeg, Drawing non-layered tidy trees in linear time, Software: Practice and Experience 44(12), 2014.

## Invariants and Assumptions

- A child starts exactly `verticalGap` after the end of its parent along the depth.
- No two nodes overlap; neighbor subtrees are at least `horizontalGap` apart in every band of depth they share.
"
Class {
	#name : 'LmNonLayeredTreeLayout',
	#superclass : 'LmTreeLayout',
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'private - demo' }
LmNonLayeredTreeLayout class >> classSizesGraph [
	"Answer the collection class hierarchy, each class a node as high as its number of methods: nodes of the same depth have very different heights."

	| graph |
	graph := LmGraph new.
	graph
		nodes: (Collection withAllSubclasses asSortedCollection: [ :a :b | a name <= b name ])
		extent: [ :each | 20 @ (each numberOfMethods max: 5) ].
	graph edgesFrom: #superclass.
	^ graph
]

{ #category : 'describing' }
LmNonLayeredTreeLayout class >> description [

	^ 'Draws the edges as a tidy tree whose levels are not aligned: each child starts the level gap below its own parent, so a tall node pushes only its own subtree down. A parent is centered over its children and neighbor subtrees are packed as close as their outlines allow. A graph that is not a tree is cut into a spanning forest. The orientation puts the roots at the top, bottom, left or right.'
]

{ #category : 'examples' }
LmNonLayeredTreeLayout class >> exampleClassSizes [
	"Inspect the collection class hierarchy with nodes as high as their number of methods: a child starts right below its own parent, not below the tallest node of its level."

	<example>
	| graph |
	graph := self classSizesGraph.
	graph layout: self instanceDefault.
	^ graph computeLayout inspect
]

{ #category : 'describing' }
LmNonLayeredTreeLayout class >> layoutName [

	^ 'Non-layered tree'
]

{ #category : 'private - demo' }
LmNonLayeredTreeLayout class >> sampleGraphOf: aCollectionOfClasses [
	"My samples are class hierarchies whose boxes are the higher the more methods they have: the depth of a node follows the height of its parent."

	^ self classHierarchyOf: aCollectionOfClasses sizedBy: [ :each | self boxExtentOf: each ]
]

{ #category : 'private' }
LmNonLayeredTreeLayout >> runClass [

	^ LmNonLayeredTreeLayoutRun
]
