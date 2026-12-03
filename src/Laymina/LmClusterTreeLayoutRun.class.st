"
I hold the state of one `LmClusterTreeLayout` computation on one level: on top of what `LmTreeLayoutRun` holds, the start of each node along its level, the end of the last node laid out at each depth, and the cursor where the next leaf goes. See `LmClusterTreeLayout` for the computation.

```
   cursor -->  [1] [2] [3] ...    leaves placed one after
                \  /     |        the other on the last level;
                [x]     [y]       each parent from the start of
                   \    /         its first child to the end of
                    [r]           its last, centered
```

## Examples

```
LmClusterTreeLayoutRun exampleCollectionHierarchy
```

## Usage

`LmClusterTreeLayout>>place:` creates me through `runClass` and sends `place:with:` once; I am then discarded.
"
Class {
	#name : 'LmClusterTreeLayoutRun',
	#superclass : 'LmTreeLayoutRun',
	#instVars : [
		'breadths',
		'depthEnds',
		'cursor'
	],
	#category : 'Laymina-Layouts-Tree',
	#package : 'Laymina',
	#tag : 'Layouts-Tree'
}

{ #category : 'private - demo' }
LmClusterTreeLayoutRun class >> layoutClass [

	^ LmClusterTreeLayout
]

{ #category : 'private' }
LmClusterTreeLayoutRun >> buildForest [
	"Take the spanning forest, then move every leaf to the last depth before computing the thickness of each depth."

	| last |
	super buildForest.
	last := depthOf inject: 0 into: [ :max :each | max max: each ].
	order do: [ :each | (childrenOf at: each) ifEmpty: [ depthOf at: each put: last ] ].
	self computeDepthSizes
]

{ #category : 'private' }
LmClusterTreeLayoutRun >> centerOf: aNode [

	^ (breadths at: aNode) + ((self breadthOf: aNode) / 2)
]

{ #category : 'private' }
LmClusterTreeLayoutRun >> descendantsOf: aNode do: aBlock [

	(childrenOf at: aNode) do: [ :each |
		aBlock value: each.
		self descendantsOf: each do: aBlock ]
]

{ #category : 'private' }
LmClusterTreeLayoutRun >> lay: aNode [
	"Give aNode and its subtree their start along the breadth. A leaf goes at the cursor. A parent is centered between its first and last child; if it would come closer than the gap to the node before it at its depth, its whole subtree moves right, which is safe because it is the rightmost subtree laid out so far."

	| children width start minimum |
	width := self breadthOf: aNode.
	children := childrenOf at: aNode.
	children isEmpty
		ifTrue: [
			start := cursor max: (self startAfterDepthOf: aNode).
			cursor := start + width + layout horizontalGap ]
		ifFalse: [
			children do: [ :each | self lay: each ].
			start := (self centerOf: children first) + (self centerOf: children last) / 2 - (width / 2).
			minimum := self startAfterDepthOf: aNode.
			start < minimum ifTrue: [
				self shift: aNode by: minimum - start.
				start := minimum ] ].
	breadths at: aNode put: start.
	depthEnds at: (depthOf at: aNode) put: start + width
]

{ #category : 'placing' }
LmClusterTreeLayoutRun >> place: aLevel with: aTreeLayout [
	"Answer the placement of aLevel as a dendrogram: leaves on the last level, in walk order."

	layout := aTreeLayout.
	level := aLevel.
	self buildForest.
	breadths := IdentityDictionary new.
	depthEnds := Dictionary new.
	cursor := 0.
	roots do: [ :each | self lay: each ].
	^ self placementFrom: breadths
]

{ #category : 'private' }
LmClusterTreeLayoutRun >> shift: aNode by: aNumber [
	"Move the descendants of aNode (already laid out) by aNumber along the breadth; the end of each depth they reach and the cursor move once."

	| depths |
	depths := Set new.
	self descendantsOf: aNode do: [ :each |
		breadths at: each put: (breadths at: each) + aNumber.
		depths add: (depthOf at: each) ].
	depths do: [ :each | depthEnds at: each put: (depthEnds at: each) + aNumber ].
	cursor := cursor + aNumber
]

{ #category : 'private' }
LmClusterTreeLayoutRun >> startAfterDepthOf: aNode [
	"Answer the smallest start keeping the gap after the last node laid out at the depth of aNode."

	^ (depthEnds at: (depthOf at: aNode) ifAbsent: [ ^ Float negativeInfinity ]) + layout horizontalGap
]
