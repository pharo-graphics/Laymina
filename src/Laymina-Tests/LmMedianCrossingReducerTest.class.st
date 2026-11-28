"
I check `LmMedianCrossingReducer`: its weighted median, its transpose step, and the orders it answers on small layerings given layer by layer, compared with `LmBarycenterCrossingReducer` where they differ.
"
Class {
	#name : 'LmMedianCrossingReducerTest',
	#superclass : 'TestCase',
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
LmMedianCrossingReducerTest >> layeringOf: anArrayOfLayers edges: anArrayOfPairs [
	"Answer a layering whose layers hold the nodes of the models of anArrayOfLayers, in that order, joined by an edge per pair of models."

	| graph level layers |
	graph := LmGraph new.
	anArrayOfLayers do: [ :layer | layer do: [ :each | graph addNode: each extent: 20 @ 10 ] ].
	anArrayOfPairs do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	level := LmLevel childrenOf: graph.
	layers := IdentityDictionary new.
	anArrayOfLayers doWithIndex: [ :layer :index | layer do: [ :each | layers at: (graph nodeFor: each) put: index ] ].
	^ LmLayering level: level layers: layers connections: level connections
]

{ #category : 'helpers' }
LmMedianCrossingReducerTest >> modelsOfLayer: anIndex of: aLayering [

	^ (aLayering layers at: anIndex) collect: [ :each | each model ] as: Array
]

{ #category : 'helpers' }
LmMedianCrossingReducerTest >> namesOfLayersOf: aLayering [
	"Answer the layers of aLayering as arrays of the models of their nodes, each dummy vertex as #dummy."

	^ aLayering layers collect: [ :layer |
		  layer
			  collect: [ :each |
				  (each isKindOf: LmDummyVertex)
					  ifTrue: [ #dummy ]
					  ifFalse: [ each model ] ]
			  as: Array ]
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
	first := LmSugiyamaLayoutTest new layeringOf: LmSugiyamaLayout sampleMedium.
	second := LmSugiyamaLayoutTest new layeringOf: LmSugiyamaLayout sampleMedium.
	LmMedianCrossingReducer new reduce: first sweeps: 8.
	LmMedianCrossingReducer new reduce: second sweeps: 8.
	self assert: (self namesOfLayersOf: first) equals: (self namesOfLayersOf: second)
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testReductionNeverAnswersMoreCrossings [

	| layering before |
	layering := LmSugiyamaLayoutTest new layeringOf: LmSugiyamaLayout sampleLarge.
	before := layering crossingCount.
	LmMedianCrossingReducer new reduce: layering sweeps: 8.
	self assert: layering crossingCount <= before
]

{ #category : 'tests' }
LmMedianCrossingReducerTest >> testTransposeSwapsTwoCrossingNeighbors [

	| layering |
	layering := self layeringOf: #( #( #a #b ) #( #x #y ) ) edges: #( #( #a #y ) #( #b #x ) ).
	LmMedianCrossingReducer new transpose: layering.
	self assert: layering crossingCount equals: 0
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
