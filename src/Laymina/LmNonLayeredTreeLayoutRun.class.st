"
I hold the state of one `LmNonLayeredTreeLayout` computation on one level. I keep the walk of `LmTreeLayoutRun` and change what a contour is (bands of depth instead of one entry per level), how contours are packed, and where each node starts along the depth. See `LmNonLayeredTreeLayout` for the computation.

```
   contour of a subtree as bands of depth (not one entry per level):
     depth  0..20  |----|
           20..60  |----------|      a tall node makes a tall band;
           60..80     |---|          subtrees are packed band to band
```

## Examples

```
LmNonLayeredTreeLayoutRun exampleCollectionHierarchy
```

## Usage

`LmNonLayeredTreeLayout>>place:` creates me through `runClass` and sends `place:with:` once; I am then discarded.
"
Class {
	#name : 'LmNonLayeredTreeLayoutRun',
	#superclass : 'LmTreeLayoutRun',
	#category : 'Laymina-Layouts-Tree',
	#package : 'Laymina',
	#tag : 'Layouts-Tree'
}

{ #category : 'private - demo' }
LmNonLayeredTreeLayoutRun class >> layoutClass [

	^ LmNonLayeredTreeLayout
]

{ #category : 'private' }
LmNonLayeredTreeLayoutRun >> bandOf: aNode [
	"Answer the depth aNode takes from its own start to the start of its children: its own depth plus the level gap."

	^ (layout depthOf: (level extentOf: aNode)) + layout verticalGap
]

{ #category : 'private' }
LmNonLayeredTreeLayoutRun >> bandsOf: aContour and: anotherContour do: aBlock [
	"Walk the depth both contours cover, both starting at depth 0, and evaluate aBlock with the end of each common band and the extent of each contour there."

	| i j |
	i := 1.
	j := 1.
	[ i <= aContour size and: [ j <= anotherContour size ] ] whileTrue: [
		| a b |
		a := aContour at: i.
		b := anotherContour at: j.
		aBlock value: (a key min: b key) value: a value value: b value.
		a key <= b key ifTrue: [ i := i + 1 ].
		b key <= a key ifTrue: [ j := j + 1 ] ]
]

{ #category : 'private' }
LmNonLayeredTreeLayoutRun >> contourOf: aNode over: aContour from: aNumber [
	"Answer the contour of the subtree of aNode: the band of aNode, then the bands of its children, which start where the band of aNode ends."

	| band |
	band := self bandOf: aNode.
	^ (OrderedCollection with: band -> (0 @ (self breadthOf: aNode)))
		  addAll: (aContour collect: [ :each | each key + band -> (each value - aNumber) ]);
		  yourself
]

{ #category : 'private' }
LmNonLayeredTreeLayoutRun >> leafContourOf: aNode [
	"Answer the contour of a leaf: a single band, as deep as the leaf plus the level gap."

	^ OrderedCollection with: (self bandOf: aNode) -> (0 @ (self breadthOf: aNode))
]

{ #category : 'private' }
LmNonLayeredTreeLayoutRun >> merge: aContour with: anotherContour [
	"Answer the contour covering both contours: where both cover a band, from the smaller start to the larger end; below that, the bands of the deeper contour."

	| merged covered deeper |
	merged := OrderedCollection new.
	self
		bandsOf: aContour
		and: anotherContour
		do: [ :end :left :right | merged add: end -> ((left x min: right x) @ (left y max: right y)) ].
	covered := merged last key.
	deeper := aContour last key > anotherContour last key
		          ifTrue: [ aContour ]
		          ifFalse: [ anotherContour ].
	merged addAll: (deeper select: [ :each | each key > covered ]).
	^ merged
]

{ #category : 'private' }
LmNonLayeredTreeLayoutRun >> offsetOf: aContour after: aMergedContour [
	"Answer the smallest shift putting aContour at least the sibling gap after aMergedContour in every band of depth both cover."

	| offset gap |
	offset := Float negativeInfinity.
	gap := layout horizontalGap.
	self bandsOf: aMergedContour and: aContour do: [ :end :left :right | offset := offset max: left y + gap - right x ].
	^ offset
]

{ #category : 'private' }
LmNonLayeredTreeLayoutRun >> pack: aCollectionOfContours [
	"Put contours side by side, each as close to the previous ones as the sibling gap allows in every band of depth they share. Answer the offsets and the merged contour."

	| merged packedOffsets |
	merged := aCollectionOfContours first.
	packedOffsets := OrderedCollection with: 0.
	aCollectionOfContours allButFirstDo: [ :contour |
		| offset |
		offset := self offsetOf: contour after: merged.
		packedOffsets add: offset.
		merged := self merge: merged with: (contour collect: [ :each | each key -> (each value + offset) ]) ].
	^ {
		  packedOffsets.
		  merged }
]

{ #category : 'private' }
LmNonLayeredTreeLayoutRun >> placementFrom: aDictionary [
	"Answer the placement of the nodes, given where each node starts along the breadth: a root starts at depth 0 and a child where the band of its parent ends."

	| placement starts |
	starts := IdentityDictionary new.
	roots do: [ :each | starts at: each put: 0 ].
	order do: [ :each | (childrenOf at: each) do: [ :child | starts at: child put: (starts at: each) + (self bandOf: each) ] ].
	placement := LmPlacement on: level.
	order do: [ :each |
		placement
			at: each
			put: (layout positionAtBreadth: (aDictionary at: each) depth: (starts at: each) extent: (level extentOf: each)) ].
	^ placement
]
