"
I check the facts an `LmGraphProfile` measures on small graphs whose answer is known: a star, a ring, a forest, a layered graph with a back edge, nodes without edges and an empty level.
"
Class {
	#name : 'LmGraphProfileTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Advisor-Tests',
	#package : 'Laymina-Advisor-Tests'
}

{ #category : 'private' }
LmGraphProfileTest >> forest [

	^ self profileOf: #( #( #a #b ) #( #a #c ) #( #x #y ) )
]

{ #category : 'private' }
LmGraphProfileTest >> layeredWithABackEdge [

	^ self profileOf: #( #( #a #b ) #( #b #c ) #( #a #c ) #( #c #a ) )
]

{ #category : 'private' }
LmGraphProfileTest >> profileOf: anArrayOfPairs [
	"Answer the profile of a level whose nodes are the models of the pairs of anArrayOfPairs, in order of appearance, 10 @ 10 each, joined by an edge per pair (source model, target model)."

	^ self profileOf: anArrayOfPairs alone: #(  )
]

{ #category : 'private' }
LmGraphProfileTest >> profileOf: anArrayOfPairs alone: aCollectionOfModels [
	"Answer the profile of a level made of the pairs of anArrayOfPairs (see profileOf:) and of nodes without edge for aCollectionOfModels."

	| graph |
	graph := LmGraph new.
	anArrayOfPairs do: [ :pair | pair do: [ :each | (graph includesModel: each) ifFalse: [ graph addNode: each extent: 10 @ 10 ] ] ].
	aCollectionOfModels do: [ :each | graph addNode: each extent: 10 @ 10 ].
	anArrayOfPairs do: [ :pair | graph addEdgeFromModel: pair first toModel: pair last ].
	^ LmGraphProfile on: (LmLevel childrenOf: graph)
]

{ #category : 'private' }
LmGraphProfileTest >> ring [

	^ self profileOf: #( #( #a #b ) #( #b #c ) #( #c #d ) #( #d #a ) )
]

{ #category : 'private' }
LmGraphProfileTest >> star [

	^ self profileOf: #( #( #r #a ) #( #r #b ) #( #r #c ) #( #r #d ) #( #r #e ) )
]

{ #category : 'tests' }
LmGraphProfileTest >> testBackEdgeRatioCountsTheEdgesClosingACycle [

	| profile |
	profile := self layeredWithABackEdge.
	self assert: profile backEdgeRatio equals: 1 / 4.
	self deny: profile isForest.
	self assert: profile depth equals: 3
]

{ #category : 'tests' }
LmGraphProfileTest >> testConcentratedMinimumLayerWidthIsTheWidestNode [

	| profile |
	profile := self profileOf: #( #( #r #a ) #( #r #b ) #( #r #c ) #( #r #d ) #( #r #e ) ).
	self assert: (profile minimumLayerWidthGap: 20 concentrating: true) equals: 10
]

{ #category : 'tests' }
LmGraphProfileTest >> testEmptyLevel [

	| profile |
	profile := self profileOf: #(  ).
	self assert: profile size equals: 0.
	self assert: profile depth equals: 0.
	self assert: profile leafRatio equals: 0.
	self assert: profile widestLayerSize equals: 0.
	self deny: profile hasHub
]

{ #category : 'tests' }
LmGraphProfileTest >> testExtentsOfTheNodes [

	| graph profile |
	graph := LmGraph new.
	graph addNode: #a extent: 10 @ 40.
	graph addNode: #b extent: 30 @ 20.
	profile := LmGraphProfile on: (LmLevel childrenOf: graph).
	self assert: profile averageExtent equals: 20 @ 30.
	self assert: profile largestExtent equals: 30 @ 40
]

{ #category : 'tests' }
LmGraphProfileTest >> testForestHasOneComponentPerTree [

	| profile |
	profile := self forest.
	self assert: profile isForest.
	self assert: profile componentCount equals: 2.
	self assert: profile leafRatio equals: 4 / 5.
	self deny: profile hasHub
]

{ #category : 'tests' }
LmGraphProfileTest >> testMinimumLayerWidthCountsTheNeighborsOfTheBusiestNode [

	| profile |
	profile := self profileOf: #( #( #r #a ) #( #r #b ) #( #r #c ) #( #r #d ) #( #r #e ) ).
	self assert: (profile minimumLayerWidthGap: 20 concentrating: false) equals: 80
]

{ #category : 'tests' }
LmGraphProfileTest >> testMinimumLayerWidthIsAtLeastTheWidestNode [

	| profile |
	profile := self profileOf: #( #( #r #a ) ).
	self assert: (profile minimumLayerWidthGap: 20 concentrating: false) equals: 10
]

{ #category : 'tests' }
LmGraphProfileTest >> testNodesWithoutEdges [

	| profile |
	profile := self profileOf: #(  ) alone: #( #a #b #c ).
	self deny: profile hasEdges.
	self assert: profile componentCount equals: 3.
	self assert: profile backEdgeRatio equals: 0.
	self assert: profile depth equals: 1.
	self assert: profile widestLayerSize equals: 3
]

{ #category : 'tests' }
LmGraphProfileTest >> testRingIsARingWithOneBackEdge [

	| profile |
	profile := self ring.
	self assert: profile isRing.
	self deny: profile isForest.
	self assert: profile componentCount equals: 1.
	self assert: profile backEdgeRatio equals: 1 / 4.
	self assert: profile depth equals: 4
]

{ #category : 'tests' }
LmGraphProfileTest >> testSharedLongEdgesShareAnEnd [

	| profile |
	profile := self profileOf: #( #( #a #b ) #( #b #x ) #( #x #y ) #( #a #c ) #( #a #d ) #( #y #c ) #( #y #d ) #( #b #y ) ).
	self assert: profile sharedLongEdgeCount equals: 2
]

{ #category : 'tests' }
LmGraphProfileTest >> testStarHasAHubAndMostlyLeaves [

	| profile |
	profile := self star.
	self assert: profile size equals: 6.
	self assert: profile edgeCount equals: 5.
	self assert: profile largestFanOut equals: 5.
	self assert: profile maximumDegree equals: 5.
	self assert: profile leafRatio equals: 5 / 6.
	self assert: profile hasHub.
	self assert: profile isForest.
	self deny: profile isRing
]

{ #category : 'tests' }
LmGraphProfileTest >> testStarIsTwoLayersDeepAndFiveWide [

	| profile |
	profile := self star.
	self assert: profile depth equals: 2.
	self assert: profile widestLayerSize equals: 5
]
