"
I hold the state of one `LmTreeLayout` computation on one level: the spanning forest (roots, children, depths), the offset of each child from its parent, and the thickness of each depth.

```
              [r]            offset of each child from its parent
         -40 /   \ +40        (packing subtrees by their contours),
          [a]     [b]         then centers from the root down;
                              thickness of each depth for the levels
```

## Examples

```
LmTreeLayoutRun exampleCollectionHierarchy
```

## Design Rationale

- Keeping this state out of `LmTreeLayout` lets one tree layout be shared by many containers.
- Offsets are relative to the parent while contours are merged, and only summed into positions at the end: shifting a subtree costs nothing.

## Usage

`LmTreeLayout>>place:` creates me and sends `place:with:` once; I am then discarded.

## Implementation Notes

- A contour is an ordered collection of points `start @ end`, one per depth below a node, relative to the start of that node; `pack:` merges contours left to right.
- Subclasses change what a contour is through `leafContourOf:`, `contourOf:over:from:` and `pack:`, and where nodes go along the depth through `placementFrom:` (see `LmNonLayeredTreeLayoutRun`).
"
Class {
	#name : 'LmTreeLayoutRun',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'level',
		'roots',
		'order',
		'childrenOf',
		'depthOf',
		'offsets',
		'depthSizes'
	],
	#category : 'Laymina-Layouts-Tree',
	#package : 'Laymina',
	#tag : 'Layouts-Tree'
}

{ #category : 'examples' }
LmTreeLayoutRun class >> exampleCollectionHierarchy [
	"Inspect the placement a run computes for a small class hierarchy, with a default instance of the layout using it."

	<example>
	^ (self instanceDefault place: LmLevel instanceCollectionHierarchy with: self layoutClass new) inspect
]

{ #category : 'instances' }
LmTreeLayoutRun class >> instanceDefault [
	"A run not used yet: LmTreeLayout>>place: creates one per call."

	<sampleInstance>
	^ self new
]

{ #category : 'private - demo' }
LmTreeLayoutRun class >> layoutClass [
	"Answer the layout class creating my instances (see LmTreeLayout>>runClass)."

	^ LmTreeLayout
]

{ #category : 'private' }
LmTreeLayoutRun >> breadthOf: aNode [

	^ layout breadthOf: (level extentOf: aNode)
]

{ #category : 'private' }
LmTreeLayoutRun >> buildForest [
	"Take the spanning forest of the level chosen by the layout (see LmForestLayout>>forestOf:) and compute the thickness of each depth."

	| forest |
	forest := layout forestOf: level.
	roots := forest roots.
	order := forest order.
	childrenOf := IdentityDictionary new.
	depthOf := IdentityDictionary new.
	order do: [ :each |
		childrenOf at: each put: (forest childrenOf: each).
		depthOf at: each put: (forest depthOf: each) ].
	self computeDepthSizes
]

{ #category : 'private' }
LmTreeLayoutRun >> computeDepthSizes [

	depthSizes := OrderedCollection new.
	order do: [ :each |
		| depth |
		depth := (depthOf at: each) + 1.
		[ depthSizes size < depth ] whileTrue: [ depthSizes add: 0 ].
		depthSizes at: depth put: ((depthSizes at: depth) max: (layout depthOf: (level extentOf: each))) ]
]

{ #category : 'private' }
LmTreeLayoutRun >> contourOf: aNode [
	"Lay out the subtree of aNode, recording the offset of each child from the start of aNode, and answer its contour, relative to the start of aNode (see leafContourOf: and contourOf:over:from:)."

	| width children packed childOffsets center start |
	width := self breadthOf: aNode.
	children := childrenOf at: aNode.
	children ifEmpty: [ ^ self leafContourOf: aNode ].
	packed := self pack: (children collect: [ :each | self contourOf: each ]).
	childOffsets := packed first.
	center := childOffsets first + ((self breadthOf: children first) / 2)
	          + (childOffsets last + ((self breadthOf: children last) / 2)) / 2.
	start := center - (width / 2).
	children with: childOffsets do: [ :each :offset | offsets at: each put: offset - start ].
	^ self contourOf: aNode over: packed second from: start
]

{ #category : 'private' }
LmTreeLayoutRun >> contourOf: aNode over: aContour from: aNumber [
	"Answer the contour of the subtree of aNode: for each depth, the extent (start @ end) it covers along the breadth, relative to the start of aNode. aContour is the merged contour of its children, relative to the first child, which starts at aNumber from aNode."

	^ (OrderedCollection with: 0 @ (self breadthOf: aNode))
		  addAll: (aContour collect: [ :each | each - aNumber ]);
		  yourself
]

{ #category : 'private' }
LmTreeLayoutRun >> leafContourOf: aNode [
	"Answer the contour of a leaf: its own extent along its depth."

	^ OrderedCollection with: 0 @ (self breadthOf: aNode)
]

{ #category : 'private' }
LmTreeLayoutRun >> pack: aCollectionOfContours [
	"Put contours side by side, each as close to the previous ones as the sibling gap allows at every common depth. Answer the offsets and the merged contour."

	| merged packedOffsets gap |
	gap := layout horizontalGap.
	merged := aCollectionOfContours first copy.
	packedOffsets := OrderedCollection with: 0.
	aCollectionOfContours allButFirstDo: [ :contour |
		| offset |
		offset := Float negativeInfinity.
		1 to: (merged size min: contour size) do: [ :depth | offset := offset max: (merged at: depth) y + gap - (contour at: depth) x ].
		packedOffsets add: offset.
		contour doWithIndex: [ :each :depth |
			| shifted |
			shifted := each + offset.
			depth <= merged size
				ifTrue: [ merged at: depth put: ((merged at: depth) x min: shifted x) @ ((merged at: depth) y max: shifted y) ]
				ifFalse: [ merged add: shifted ] ] ].
	^ {
		  packedOffsets.
		  merged }
]

{ #category : 'placing' }
LmTreeLayoutRun >> place: aLevel with: aTreeLayout [
	"Answer the placement of aLevel as a tidy forest."

	| rootOffsets breadths |
	layout := aTreeLayout.
	level := aLevel.
	self buildForest.
	offsets := IdentityDictionary new.
	rootOffsets := (self pack: (roots collect: [ :each | self contourOf: each ])) first.
	breadths := IdentityDictionary new.
	roots with: rootOffsets do: [ :each :offset | breadths at: each put: offset ].
	order do: [ :each | (childrenOf at: each) do: [ :child | breadths at: child put: (breadths at: each) + (offsets at: child) ] ].
	^ self placementFrom: breadths
]

{ #category : 'private' }
LmTreeLayoutRun >> placementFrom: aDictionary [
	"Answer the placement of the nodes, given where each node starts along its level; nodes are centered in the thickness of their level."

	| placement starts start |
	starts := OrderedCollection new.
	start := 0.
	depthSizes do: [ :each |
		starts add: start.
		start := start + each + layout verticalGap ].
	placement := LmPlacement on: level.
	order do: [ :each |
		| extent depth |
		extent := level extentOf: each.
		depth := (depthOf at: each) + 1.
		placement at: each put: (layout
			 positionAtBreadth: (aDictionary at: each)
			 depth: (starts at: depth) + ((depthSizes at: depth) - (layout depthOf: extent) / 2)
			 extent: extent) ].
	^ placement
]
