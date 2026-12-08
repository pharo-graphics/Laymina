"
I test laying out a graph from a previous `LmLayoutResult` (`LmGraph>>computeLayoutFrom:`, backlog J4): nodes kept since keep their place as far as each layout can, measured by `LmLayoutResult>>displacementFrom:` and `orderChangesFrom:`.

```
  previous result          one node added, laid out from it
   a --- b                   a --- b
   |                         |     |
   c                         c     n      a, b, c stay where they were
```

Force and stress start from the previous centers; Sugiyama starts crossing reduction from the previous order in each layer; the component packer keeps components where they were.
"
Class {
	#name : 'LmIncrementalLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmIncrementalLayoutTest >> graphWithNewNodeOf: aSample [
	"Answer the graph of aSample with one more node, joined to its first node."

	| graph |
	graph := aSample graph.
	graph addNode: #newNode extent: 30 @ 20.
	graph addEdgeFromModel: #newNode toModel: graph children first model.
	^ graph
]

{ #category : 'private' }
LmIncrementalLayoutTest >> sample: aString of: aLayoutClass [

	^ aLayoutClass samples detect: [ :each | each name = aString ]
]

{ #category : 'tests' }
LmIncrementalLayoutTest >> testForceMovesKeptNodesLessThanFromScratch [

	| sample previous scratch result |
	sample := self sample: 'Package dependencies' of: LmForceLayout.
	previous := sample graph computeLayout.
	scratch := (self graphWithNewNodeOf: sample) computeLayout.
	result := (self graphWithNewNodeOf: sample) computeLayoutFrom: previous.
	self assert: (result displacementFrom: previous) * 5 < (scratch displacementFrom: previous).
	self assert: (result orderChangesFrom: previous) < (scratch orderChangesFrom: previous)
]

{ #category : 'tests' }
LmIncrementalLayoutTest >> testFromNilIsFromScratch [

	#( #( 'State machine' LmSugiyamaLayout ) #( 'Two clusters' LmForceLayout ) #( 'Two clusters' LmStressLayout ) ) do: [ :each |
		| sample scratch fromNil |
		sample := self sample: each first of: (self class environment at: each second).
		scratch := sample graph computeLayout.
		fromNil := sample graph computeLayoutFrom: nil.
		self assert: (fromNil displacementFrom: scratch) equals: 0 ]
]

{ #category : 'tests' }
LmIncrementalLayoutTest >> testLinesKeepThePreviousOrder [

	| previous graph result |
	graph := LmGraph new.
	graph nodes: #( #a #b #c #d ) extent: [ :each | 20 @ 10 ].
	graph layout: LmHorizontalLineLayout new.
	previous := graph computeLayout.
	graph := LmGraph new.
	graph nodes: #( #d #c #new #b #a ) extent: [ :each | 20 @ 10 ].
	graph layout: LmHorizontalLineLayout new.
	result := graph computeLayoutFrom: previous.
	self assert: (result orderChangesFrom: previous) equals: 0.
	self assert: ((result absoluteBoundsOfModel: #new) center x
		 between: (result absoluteBoundsOfModel: #c) center x
		 and: (result absoluteBoundsOfModel: #d) center x)
]

{ #category : 'tests' }
LmIncrementalLayoutTest >> testNewNodeStartsNearItsNeighbors [

	| graph previous result |
	graph := LmGraph new.
	graph nodes: #( #a #b ) extent: [ :each | 20 @ 10 ].
	graph addEdgeFromModel: #a toModel: #b.
	graph layout: LmForceLayout new.
	previous := graph computeLayout.
	graph := LmGraph new.
	graph nodes: #( #a #b #c ) extent: [ :each | 20 @ 10 ].
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #c toModel: #a.
	graph layout: LmForceLayout new.
	result := graph computeLayoutFrom: previous.
	self assert: ((result absoluteBoundsOfModel: #c) center distanceTo: (result absoluteBoundsOfModel: #a) center) < 100
]

{ #category : 'tests' }
LmIncrementalLayoutTest >> testNodeInAnotherParentCountsAsNew [

	| graph previous level |
	graph := LmGraph new.
	graph nodes: #( #box #a ) extent: [ :each | 20 @ 10 ] children: [ :each |
		each = #box
			ifTrue: [ #( #b ) ]
			ifFalse: [ #(  ) ] ].
	previous := graph computeLayout.
	graph := LmGraph new.
	graph nodes: #( #box #a #b ) extent: [ :each | 20 @ 10 ] children: [ :each | #(  ) ].
	level := LmLayoutEngine new
		         computeLayoutOf: graph from: previous;
		         previousCentersOf: graph.
	self assert: (level keys collect: [ :each | each model ] as: Set) equals: #( #box #a ) asSet
]

{ #category : 'tests' }
LmIncrementalLayoutTest >> testRemovedNodeIsDropped [

	| previous graph result |
	previous := (self sample: 'State machine' of: LmSugiyamaLayout) graph computeLayout.
	graph := LmGraph new.
	graph
		nodes: (previous graph children collect: [ :each | each model ]) allButLast
		extent: [ :each | each asString size * 7 + 12 @ 22 ].
	graph layout: LmSugiyamaLayout new.
	result := graph computeLayoutFrom: previous.
	self assert: (result keptModelsFrom: previous) size equals: previous graph children size - 1
]

{ #category : 'tests' }
LmIncrementalLayoutTest >> testStressMovesKeptNodesLessThanFromScratch [

	| sample previous scratch result |
	sample := self sample: 'Ring' of: LmStressLayout.
	previous := sample graph computeLayout.
	scratch := (self graphWithNewNodeOf: sample) computeLayout.
	result := (self graphWithNewNodeOf: sample) computeLayoutFrom: previous.
	self assert: (result displacementFrom: previous) * 3 < (scratch displacementFrom: previous)
]

{ #category : 'tests' }
LmIncrementalLayoutTest >> testSugiyamaFromItsOwnResultDoesNotMove [

	| graph previous |
	graph := (self sample: 'State machine' of: LmSugiyamaLayout) graph.
	previous := graph computeLayout.
	self assert: ((graph computeLayoutFrom: previous) displacementFrom: previous) equals: 0
]

{ #category : 'tests' }
LmIncrementalLayoutTest >> testSugiyamaKeepsTheOrderWhenANodeIsAdded [

	| sample previous scratch result |
	sample := self sample: 'Package dependencies' of: LmSugiyamaLayout.
	previous := sample graph computeLayout.
	scratch := (self graphWithNewNodeOf: sample) computeLayout.
	result := (self graphWithNewNodeOf: sample) computeLayoutFrom: previous.
	self assert: (scratch orderChangesFrom: previous) > 0.
	self assert: (result orderChangesFrom: previous) equals: 0
]

{ #category : 'tests' }
LmIncrementalLayoutTest >> testTransposedLevelTransposesPreviousCenters [

	| graph level node |
	graph := LmGraph new.
	graph nodes: #( #a ) extent: [ :each | 20 @ 10 ].
	node := graph nodeFor: #a.
	level := LmLevel childrenOf: graph.
	level setPreviousCenters: (IdentityDictionary new
		 at: node put: 3 @ 7;
		 yourself).
	self assert: (level transposed previousCenterOf: node) equals: 7 @ 3.
	self assert: ((level restrictedTo: { node }) previousCenterOf: node) equals: 3 @ 7
]
