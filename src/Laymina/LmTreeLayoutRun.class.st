"
I hold the state of one `LmTreeLayout` computation on one level: the spanning forest (roots, children, depths), the offset of each child from its parent, and the thickness of each depth.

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
	"Inspect the placement a run computes for a small class hierarchy."

	<example>
	^ (self instanceDefault place: LmLevel instanceCollectionHierarchy with: LmTreeLayout new) inspect
]

{ #category : 'instances' }
LmTreeLayoutRun class >> instanceDefault [
	"A run not used yet: LmTreeLayout>>place: creates one per call."

	<sampleInstance>
	^ self new
]

{ #category : 'private' }
LmTreeLayoutRun >> breadthOf: aNode [

	^ layout breadthOf: (level extentOf: aNode)
]

{ #category : 'private' }
LmTreeLayoutRun >> buildForest [
	"Take a spanning forest of the level: roots are the nodes without predecessor, in level order, then the first unreached node of each remaining cycle. Each node is the child of the first node that reaches it in a depth-first walk."

	| visited |
	roots := OrderedCollection new.
	order := OrderedCollection new.
	childrenOf := IdentityDictionary new.
	depthOf := IdentityDictionary new.
	visited := IdentitySet new.
	(level nodes select: [ :each | (level predecessorsOf: each) isEmpty ]) , level nodes do: [ :each |
		(visited includes: each) ifFalse: [
			visited add: each.
			roots add: each.
			self grow: each depth: 0 visited: visited ] ].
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
	"Lay out the subtree of aNode, recording the offset of each child from the start of aNode, and answer its contour: for each depth below aNode, the extent (start @ end) the subtree covers, relative to the start of aNode."

	| width children packed childOffsets center start contour |
	width := self breadthOf: aNode.
	children := childrenOf at: aNode.
	children ifEmpty: [ ^ OrderedCollection with: 0 @ width ].
	packed := self pack: (children collect: [ :each | self contourOf: each ]).
	childOffsets := packed first.
	center := childOffsets first + ((self breadthOf: children first) / 2)
	          + (childOffsets last + ((self breadthOf: children last) / 2)) / 2.
	start := center - (width / 2).
	children with: childOffsets do: [ :each :offset | offsets at: each put: offset - start ].
	contour := OrderedCollection with: 0 @ width.
	packed second do: [ :each | contour add: each - start ].
	^ contour
]

{ #category : 'private' }
LmTreeLayoutRun >> grow: aNode depth: anInteger visited: aSet [

	| children |
	children := OrderedCollection new.
	childrenOf at: aNode put: children.
	depthOf at: aNode put: anInteger.
	order add: aNode.
	(level successorsOf: aNode) do: [ :each |
		(aSet includes: each) ifFalse: [
			aSet add: each.
			children add: each.
			self grow: each depth: anInteger + 1 visited: aSet ] ]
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
