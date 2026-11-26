"
I check `LmGridLayout`: square and fixed column counts, and cells sized by their widest and tallest nodes.
"
Class {
	#name : 'LmGridLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmGridLayoutTest >> resultOf: aLayout count: anInteger [

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	graph nodes: (1 to: anInteger) extent: [ :each | 10 @ 10 ].
	^ graph computeLayout
]

{ #category : 'tests' }
LmGridLayoutTest >> testColumnCountNeverExceedsNodeCount [

	self
		assert: ((LmGridLayout new
			  columns: 5;
			  yourself) columnCountFor: 3)
		equals: 3
]

{ #category : 'tests' }
LmGridLayoutTest >> testColumnsAreAsWideAsTheirWidestNode [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmGridLayout new
		 columns: 2;
		 gap: 0;
		 yourself).
	graph addNode: 1 extent: 30 @ 10.
	graph addNode: 2 extent: 10 @ 10.
	graph addNode: 3 extent: 10 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOfModel: 2) origin equals: 30 @ 0.
	self assert: (result boundsOfModel: 3) floatCenter equals: 15 @ 15
]

{ #category : 'tests' }
LmGridLayoutTest >> testColumnsTurnSquareOff [

	| layout |
	layout := LmGridLayout new
		          columns: 2;
		          yourself.
	self deny: layout isSquare.
	self assert: (layout columnCountFor: 9) equals: 2
]

{ #category : 'tests' }
LmGridLayoutTest >> testSquareGridHasAsManyColumnsAsRows [

	| result |
	result := self
		          resultOf: (LmGridLayout new
			           gap: 0;
			           yourself)
		          count: 9.
	self assert: (result boundsOfModel: 4) origin equals: 0 @ 10.
	self assert: (result boundsOfModel: 9) origin equals: 20 @ 20
]

{ #category : 'tests' }
LmGridLayoutTest >> testSquareGridRoundsColumnsUp [

	self assert: (LmGridLayout new columnCountFor: 10) equals: 4
]
