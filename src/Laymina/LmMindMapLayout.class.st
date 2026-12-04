"
I lay out the edges of a level as a mind map (AntV G6's mindmap): each root in the middle, its children split between its right and its left, and each side a tidy tree growing away from the root. I suit a topic and its subtopics, or a class with its many subclasses, read from the center outward. See `LmForestLayout` for the spanning forest.

```
   b2 --+                        +-- a1
        +-- b --+        +-- a --+-- a2
   b1 --+       |        |       +-- a3
                +-- [r] -+
           c ---+        +-- d
   left side: b (2 below it) and c     right side: a (3) and d
   balanced by subtree size: each child goes to the lighter side
```

## Examples

```
LmMindMapLayout exampleTopics
```

## Design Rationale

- Each side is drawn by an `LmTreeLayout` growing `#leftRight` or `#rightLeft` on the root and the subtrees of that side, then the two drawings are joined at the root: I reuse the tidy tree rather than a mirrored copy of it, with its `horizontalGap` (between siblings) and `verticalGap` (between a node and its children, here horizontal).
- Children are split in their order, each going to the side holding fewer nodes so far, a tie going right (G6 starts on the right): both sides stay about as tall. `leftSide:` (a block on models answering true for the left) replaces the split, for a fixed reading.
- The side trees are given only the edges of my spanning forest, so they draw exactly my forest, with my parent choice and children order.
- A forest with several roots gives several mind maps, stacked from top to bottom, `horizontalGap` apart.

## Usage

1. Users create me (`LmMindMapLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`, add to those of `LmForestLayout`: `horizontalGap` (20) between siblings and stacked mind maps, `verticalGap` (40) between a node and its children.
3. `LmLayoutEngine` sends me `place:` once per container using me; I keep no state between two calls.
"
Class {
	#name : 'LmMindMapLayout',
	#superclass : 'LmForestLayout',
	#instVars : [
		'horizontalGap',
		'verticalGap',
		'leftSideBlock'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmMindMapLayout class >> description [

	^ 'Puts each root in the middle and its children on its right and its left, balanced by subtree size; each side is a tidy tree growing away from the root.'
]

{ #category : 'examples' }
LmMindMapLayout class >> exampleTopics [
	"Inspect the mind map of the large class tree: its root in the middle, its subtrees on both sides."

	<example>
	^ self largeTreeSample graph computeLayout inspect
]

{ #category : 'instances' }
LmMindMapLayout class >> instanceTopics [
	"A mind map with wide level gaps, for topics with long labels."

	<sampleInstance>
	^ self new
		  verticalGap: 60;
		  yourself
]

{ #category : 'describing' }
LmMindMapLayout class >> layoutName [

	^ 'Mind map'
]

{ #category : 'describing' }
LmMindMapLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #horizontalGap)
		label: 'Sibling gap';
		default: 20;
		minimum: 0;
		help: 'Space between two neighbor subtrees, and between two stacked mind maps.'.
	(aBuilder number: #verticalGap)
		label: 'Level gap';
		default: 40;
		minimum: 0;
		help: 'Space between a node and its children.'
]

{ #category : 'private' }
LmMindMapLayout >> addSubtreeOf: aNode in: aForest to: aCollection [

	aCollection add: aNode.
	(aForest childrenOf: aNode) do: [ :each | self addSubtreeOf: each in: aForest to: aCollection ]
]

{ #category : 'private' }
LmMindMapLayout >> extentsOf: aCollection in: aLevel [

	| extents |
	extents := IdentityDictionary new.
	aCollection do: [ :each | extents at: each put: (aLevel extentOf: each) ].
	^ extents
]

{ #category : 'private' }
LmMindMapLayout >> forestEdgesOf: aCollection in: aForest level: aLevel [
	"Answer an edge of aLevel for each parent and child of aForest both in aCollection, in the direction my forest follows."

	| members |
	members := aCollection asIdentitySet.
	^ aCollection flatCollect: [ :parent |
		  (aForest childrenOf: parent) select: [ :child | members includes: child ] thenCollect: [ :child |
			  aLevel edges detect: [ :edge |
				  edgeDirection = #backward
					  ifTrue: [ edge source == child and: [ edge target == parent ] ]
					  ifFalse: [ edge source == parent and: [ edge target == child ] ] ] ] ]
]

{ #category : 'accessing' }
LmMindMapLayout >> horizontalGap [

	^ horizontalGap
]

{ #category : 'accessing' }
LmMindMapLayout >> horizontalGap: aNumber [

	horizontalGap := aNumber
]

{ #category : 'initialization' }
LmMindMapLayout >> initialize [

	super initialize.
	horizontalGap := 20.
	verticalGap := 40
]

{ #category : 'accessing' }
LmMindMapLayout >> leftSide: aBlock [
	"Put on the left of its root each child whose model aBlock answers true for, the others on the right, instead of balancing the sides."

	leftSideBlock := aBlock
]

{ #category : 'private' }
LmMindMapLayout >> levelOf: aRoot children: aCollection in: aForest level: aLevel [
	"Answer the level of aRoot and the subtrees of aCollection, in the order of aForest, with only the edges of aForest."

	| nodes |
	nodes := OrderedCollection with: aRoot.
	aCollection do: [ :each | self addSubtreeOf: each in: aForest to: nodes ].
	^ LmLevel nodes: nodes extents: (self extentsOf: nodes in: aLevel) edges: (self forestEdgesOf: nodes in: aForest level: aLevel)
]

{ #category : 'private' }
LmMindMapLayout >> mindMapOf: aRoot in: aForest level: aLevel [
	"Answer the placement of the tree of aRoot, on aLevel: each side laid out by a tree layout growing away from aRoot, every side moved so that aRoot is where the first side put it."

	| placements map anchor |
	map := LmPlacement on: aLevel.
	placements := OrderedCollection new.
	(self sidesOf: aRoot in: aForest) keysAndValuesDo: [ :orientation :children |
		children ifNotEmpty: [
			placements add: (self
				 placementOf: (self
					  levelOf: aRoot
					  children: children
					  in: aForest
					  level: aLevel)
				 orientation: orientation) ] ].
	placements ifEmpty: [
		map at: aRoot put: 0 @ 0.
		^ map ].
	anchor := placements first positionOf: aRoot.
	placements do: [ :each |
		each translateBy: anchor - (each positionOf: aRoot).
		each positionsDo: [ :node :position | map at: node put: position ] ].
	^ map
]

{ #category : 'placing' }
LmMindMapLayout >> place: aLevel [
	"Lay out the mind map of each root of my spanning forest, then stack them from top to bottom."

	| forest placement top |
	placement := LmPlacement on: aLevel.
	aLevel isEmpty ifTrue: [ ^ placement ].
	forest := self forestOf: aLevel.
	top := 0.
	forest roots do: [ :root |
		| map bounds |
		map := self mindMapOf: root in: forest level: aLevel.
		bounds := map bounds.
		map translateBy: 0 @ top - bounds origin.
		map positionsDo: [ :node :position | placement at: node put: position ].
		top := top + bounds height + horizontalGap ].
	^ placement
]

{ #category : 'private' }
LmMindMapLayout >> placementOf: aSideLevel orientation: aSymbol [
	"Answer the placement of aSideLevel by a tree layout growing toward aSymbol, with my gaps and edge direction."

	^ (LmTreeLayout new
		   orientation: aSymbol;
		   horizontalGap: horizontalGap;
		   verticalGap: verticalGap;
		   edgeDirection: edgeDirection;
		   yourself) place: aSideLevel
]

{ #category : 'private' }
LmMindMapLayout >> sidesOf: aRoot in: aForest [
	"Answer the children of aRoot by orientation of their side, in their order: #rightLeft for the left side, #leftRight for the right side."

	| left right leftSize rightSize |
	left := OrderedCollection new.
	right := OrderedCollection new.
	leftSize := 0.
	rightSize := 0.
	(aForest childrenOf: aRoot) do: [ :each |
		| size |
		size := self sizeOf: each in: aForest.
		(leftSideBlock ifNil: [ leftSize < rightSize ] ifNotNil: [ leftSideBlock value: each model ])
			ifTrue: [
				left add: each.
				leftSize := leftSize + size ]
			ifFalse: [
				right add: each.
				rightSize := rightSize + size ] ].
	^ OrderedDictionary new
		  at: #leftRight put: right;
		  at: #rightLeft put: left;
		  yourself
]

{ #category : 'private' }
LmMindMapLayout >> sizeOf: aNode in: aForest [
	"Answer the number of nodes of the subtree of aNode."

	^ (aForest childrenOf: aNode) inject: 1 into: [ :sum :each | sum + (self sizeOf: each in: aForest) ]
]

{ #category : 'accessing' }
LmMindMapLayout >> verticalGap [

	^ verticalGap
]

{ #category : 'accessing' }
LmMindMapLayout >> verticalGap: aNumber [

	verticalGap := aNumber
]
