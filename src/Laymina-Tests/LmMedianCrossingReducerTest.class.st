"
I check `LmMedianCrossingReducer`: its weighted median, its transpose step, and the orders it answers on small layerings given layer by layer, compared with `LmBarycenterCrossingReducer` where they differ.
"
Class {
	#name : 'LmMedianCrossingReducerTest',
	#superclass : 'LmLayeringTestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmMedianCrossingReducerTest >> farNeighborLayering [
	"Node p has neighbors at positions 1, 2, 3 and 10 above, node q one at 4: their means are equal, but most edges of p go left. In this order they cross three times."

	^ self
		  layeringOf: #( #( #n1 #n2 #n3 #n4 #n5 #n6 #n7 #n8 #n9 #n10 ) #( #q #p ) )
		  edges: #( #( #n1 #p ) #( #n2 #p ) #( #n3 #p ) #( #n10 #p ) #( #n4 #q ) )
]

{ #category : 'helpers' }
LmMedianCrossingReducerTest >> pairsToSwapIn: aLayering [
	"Answer how many pairs of neighbors in a layer of aLayering, not kept in order, would cross less the other way round."

	| reducer positions |
	reducer := LmMedianCrossingReducer new.
	positions := IdentityDictionary new.
	aLayering layers do: [ :each | positions addAll: (reducer positionsIn: each) ].
	^ aLayering layers inject: 0 into: [ :sum :layer |
		  (1 to: layer size - 1) inject: sum into: [ :count :index |
			  | left right |
			  left := layer at: index.
			  right := layer at: index + 1.
			  ((aLayering keepsOrderOf: left and: right) not and: [
				   reducer
					   swapLowersCrossingsOf: left
					   and: right
					   in: aLayering
					   positions: positions ])
				  ifTrue: [ count + 1 ]
				  ifFalse: [ count ] ] ]
]

{ #category : 'helpers' }
LmMedianCrossingReducerTest >> randomLayeringOnSeed: anInteger [
	"Answer the layering of a random acyclic graph of 80 nodes and 200 edges, its layers sorted once downward by median, so that transposing has work to do."

	| layering |
	layering := LmSugiyamaLayoutTest new layeringOf: (LmSugiyamaBenchmark nodes: 80 edges: 200 seed: anInteger) graph.
	LmMedianCrossingReducer new sweepDown: layering.
	^ layering
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testHeavyEdgeDrawsItsEndUnderIt [
	"x has neighbors at positions 1, 2 and 3, y one at 2: alike, x comes first. With weight 3, the edge from c counts three times and x goes right of y."

	| layering |
	layering := self
		            layeringOf: #( #( #a #b #c ) #( #x #y ) )
		            weightedEdges: #( #( #a #x 1 ) #( #b #x 1 ) #( #c #x 3 ) #( #b #y 1 ) ).
	LmMedianCrossingReducer new sweepDown: layering.
	self assert: (self modelsOfLayer: 2 of: layering) equals: #( #y #x )
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testNodeGoesWhereMostOfItsEdgesGo [

	| layering |
	layering := self farNeighborLayering.
	LmMedianCrossingReducer new reduce: layering sweeps: 1.
	self assert: (self modelsOfLayer: 2 of: layering) equals: #( #p #q ).
	self assert: layering crossingCount equals: 0
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testNodesWithoutNeighborsKeepTheirPlace [

	| layering |
	layering := self layeringOf: #( #( #a #b ) #( #y #lonely #x ) ) edges: #( #( #a #x ) #( #b #y ) ).
	LmMedianCrossingReducer new reduce: layering sweeps: 1.
	self assert: (self modelsOfLayer: 2 of: layering) equals: #( #x #lonely #y )
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testReductionIsDeterministic [

	| first second |
	first := LmSugiyamaLayoutTest new layeringOf: LmSugiyamaLayout samplePackages graph.
	second := LmSugiyamaLayoutTest new layeringOf: LmSugiyamaLayout samplePackages graph.
	LmMedianCrossingReducer new reduce: first sweeps: 8.
	LmMedianCrossingReducer new reduce: second sweeps: 8.
	self assert: (self namesOfLayersOf: first) equals: (self namesOfLayersOf: second)
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testReductionNeverAnswersMoreCrossings [

	| layering before |
	layering := LmSugiyamaLayoutTest new layeringOf: LmSugiyamaLayout sampleLargeGraph graph.
	before := layering crossingCount.
	LmMedianCrossingReducer new reduce: layering sweeps: 8.
	self assert: layering crossingCount <= before
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testTransposeLeavesNoPairToSwap [

	1 to: 5 do: [ :seed |
		| layering |
		layering := self randomLayeringOnSeed: seed.
		self assert: (self pairsToSwapIn: layering) > 0.
		LmMedianCrossingReducer new transpose: layering.
		self assert: (self pairsToSwapIn: layering) equals: 0 ]
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testTransposeSwapsTwoCrossingNeighbors [

	| layering |
	layering := self layeringOf: #( #( #a #b ) #( #x #y ) ) edges: #( #( #a #y ) #( #b #x ) ).
	LmMedianCrossingReducer new transpose: layering.
	self assert: layering crossingCount equals: 0
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testTransposeTestsAgainThePairsAboveASwap [
	"In the first round, u v has nothing to gain, then x y swap for the layer below; this makes u v cross, so u v must be tested again."

	| layering |
	layering := self
		            layeringOf: #( #( #u #v ) #( #x #y ) #( #p #q1 #q2 ) )
		            edges: #( #( #u #x ) #( #v #y ) #( #x #q1 ) #( #x #q2 ) #( #y #p ) ).
	LmMedianCrossingReducer new transpose: layering.
	self assert: (self namesOfLayersOf: layering) equals: #( #( #v #u ) #( #y #x ) #( #p #q1 #q2 ) )
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testTransposeWeighsTheLayersAboveAndBelow [
	"Swapping u and v removes the crossing below but makes two above: they stay, and the crossing below goes by swapping x and y."

	| layering |
	layering := self
		            layeringOf: #( #( #a #b #c ) #( #u #v ) #( #x #y ) )
		            edges: #( #( #a #u ) #( #b #v ) #( #c #v ) #( #u #y ) #( #v #x ) ).
	LmMedianCrossingReducer new transpose: layering.
	self assert: (self modelsOfLayer: 2 of: layering) equals: #( #u #v ).
	self assert: (self modelsOfLayer: 3 of: layering) equals: #( #y #x )
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testWeightedMedianLeansTowardTheCloserNeighbors [

	| reducer |
	reducer := LmMedianCrossingReducer new.
	self assert: (reducer weightedMedianOf: #( 1 2 3 10 )) equals: 2.125.
	self assert: (reducer weightedMedianOf: #( 1 2 9 10 )) equals: 5.5.
	self assert: (reducer weightedMedianOf: #( 1 3 )) equals: 2.
	self assert: (reducer weightedMedianOf: #( 1 2 7 )) equals: 2.
	self assert: (reducer weightedMedianOf: #( 4 )) equals: 4
]
