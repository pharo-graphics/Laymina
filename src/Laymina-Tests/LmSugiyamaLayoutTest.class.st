"
I check `LmSugiyamaLayout` and its phases: downward edges, bends of long edges, broken cycles, crossing reduction, gaps, crossing counts and layering.
"
Class {
	#name : 'LmSugiyamaLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmSugiyamaLayoutTest >> binaryTreeOf: anExtent [
	"Answer a complete binary tree of 15 nodes of anExtent, numbered as in a heap: node i has children 2i and 2i + 1."

	| graph |
	graph := LmGraph new.
	1 to: 15 do: [ :each | graph addNode: each extent: anExtent ].
	2 to: 15 do: [ :each | graph addEdgeFromModel: each // 2 toModel: each ].
	^ graph
]

{ #category : 'tests - layering' }
LmSugiyamaLayoutTest >> chainWithAMinimumLength [
	"A chain a -> b -> c whose edge from a to b must cross three layers."

	| graph |
	graph := LmGraph new.
	#( #a #b #c ) do: [ :each | graph addNode: each extent: 10 @ 10 ].
	(graph addEdgeFromModel: #a toModel: #b) minimumLength: 3.
	graph addEdgeFromModel: #b toModel: #c.
	^ graph
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> childrenOrderOf: aLayout [
	"Lay out a root with three children, #c #a #b in that order, with aLayout; answer the children from left to right."

	| graph result |
	graph := LmGraph new.
	graph nodes: #( #r #c #a #b ) extent: [ :each | 20 @ 10 ].
	#( #c #a #b ) do: [ :each | graph addEdgeFromModel: #r toModel: each ].
	graph layout: aLayout.
	result := graph computeLayout.
	^ #( #c #a #b ) asSortedCollection: [ :x :y | (result boundsOfModel: x) left <= (result boundsOfModel: y) left ]
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> crossedGraph [
	"In insertion order, a1-b2 and a2-b1 cross."

	| graph |
	graph := self graphWithEdges: #(  ).
	#( #a1 #a2 #b1 #b2 ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	graph addEdgeFromModel: #a1 toModel: #b2.
	graph addEdgeFromModel: #a2 toModel: #b1.
	^ graph
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> does: aSegment cross: anotherSegment [
	"Segments are (upper position @ lower position); they cross when their ends are in opposite orders."

	| upperDifference lowerDifference |
	upperDifference := aSegment x - anotherSegment x.
	lowerDifference := aSegment y - anotherSegment y.
	^ upperDifference * lowerDifference < 0
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> graphWithEdges: anArray [
	"anArray holds pairs of models; every model gets a 20 @ 10 node, in order of appearance."

	| graph |
	graph := LmGraph new.
	graph layout: (LmSugiyamaLayout new
		 layerGap: 30;
		 nodeGap: 10;
		 yourself).
	graph router: LmPolylineRouter new.
	anArray do: [ :pair | pair do: [ :each | (graph includesModel: each) ifFalse: [ graph addNode: each extent: 20 @ 10 ] ] ].
	anArray do: [ :pair | graph addEdgeFromModel: pair first toModel: pair last ].
	^ graph
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> isAcyclic: aCollectionOfConnections [
	"Answer whether the connections (source -> target) have no cycle: removing sources one by one removes every node."

	| inDegrees sources removed |
	inDegrees := IdentityDictionary new.
	aCollectionOfConnections do: [ :each |
		inDegrees at: each key ifAbsentPut: [ 0 ].
		inDegrees at: each value put: (inDegrees at: each value ifAbsent: [ 0 ]) + 1 ].
	sources := (inDegrees keys select: [ :each | (inDegrees at: each) = 0 ]) asOrderedCollection.
	removed := 0.
	[ sources isEmpty ] whileFalse: [
		| node |
		node := sources removeFirst.
		removed := removed + 1.
		aCollectionOfConnections do: [ :each |
			each key == node ifTrue: [
				inDegrees at: each value put: (inDegrees at: each value) - 1.
				(inDegrees at: each value) = 0 ifTrue: [ sources add: each value ] ] ] ].
	^ removed = inDegrees size
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> layeringOf: aGraph [
	"Answer the layering LmSugiyamaLayout reduces the crossings of, for the top level of aGraph, assumed connected enough to be one problem."

	| level mapping acyclic |
	level := LmLevel childrenOf: aGraph.
	mapping := LmDepthFirstCycleRemover new acyclicConnectionsOf: level.
	acyclic := (level connections collect: [ :each | mapping at: each ] as: OrderedCollection) removeDuplicates.
	^ LmLayering level: level layers: (LmShortEdgesLayerer new layersOf: level connections: acyclic) connections: acyclic
]

{ #category : 'tests - layering' }
LmSugiyamaLayoutTest >> layersOf: aGraph with: aLayerer [
	"Answer the layer of the model of each node of aGraph, assumed acyclic, given by aLayerer."

	| level layers |
	level := LmLevel childrenOf: aGraph.
	layers := aLayerer layersOf: level connections: level connections.
	^ aGraph nodes inject: Dictionary new into: [ :result :each |
		  result
			  at: each model put: (layers at: each);
			  yourself ]
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> pairwiseCrossingCountBelow: anIndex of: aLayering [
	"Count the crossings between layer anIndex and the next by comparing every pair of segments, each segment as (upper position @ lower position)."

	| upper lower segments count |
	upper := aLayering layers at: anIndex.
	lower := aLayering layers at: anIndex + 1.
	segments := upper flatCollect: [ :each |
		            (aLayering successorsOf: each) collect: [ :target | (upper indexOf: each) @ (lower indexOf: target) ] ].
	count := 0.
	segments doWithIndex: [ :segment :index |
		count := count + ((segments allButFirst: index) count: [ :other | self does: segment cross: other ]) ].
	^ count
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> reversedIn: aMapping [
	"Answer the connections aMapping reverses, as model associations, sorted."

	^ (aMapping associations
		   select: [ :each | each key ~= each value ]
		   thenCollect: [ :each | each key key model -> each key value model ]) asArray sorted: [ :x :y |
		  x key < y key or: [ x key = y key and: [ x value <= y value ] ] ]
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testBottomUpOrientationPutsTargetsAbove [

	| graph result |
	graph := self graphWithEdges: #( #( #a #b ) ).
	graph layout orientation: #bottomUp.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) bottom < (result boundsOfModel: #a) top
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testChildrenKeepTheGraphOrderByDefault [

	self assert: (self childrenOrderOf: LmSugiyamaLayout new) asArray equals: #( #c #a #b )
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testChildrenSortBlockSortsTheNodesOfALayer [

	self
		assert: (self childrenOrderOf: (LmSugiyamaLayout new
			  childrenSortBlock: [ :x :y | x <= y ];
			  yourself)) asArray
		equals: #( #a #b #c )
]

{ #category : 'tests - maximum layer width' }
LmSugiyamaLayoutTest >> testComponentsWrapAtTheMaximumLayerWidth [

	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: 10) extent: [ :each | 30 @ 20 ].
	graph layout: (LmSugiyamaLayout new
		 maximumLayerWidth: 100;
		 yourself).
	self assert: graph computeLayout extent x <= 100
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testCoordinatesAreNotFractions [

	| result |
	result := LmSugiyamaLayout sampleMedium computeLayout.
	result graph nodes do: [ :each |
		| origin |
		origin := (result absoluteBoundsOf: each) origin.
		self deny: (origin x isFraction or: [ origin y isFraction ]) description: each model ]
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testCrossingCountAgreesWithPairwiseCounting [

	| layering random |
	layering := self layeringOf: LmSugiyamaLayout sampleLarge.
	random := Random seed: 42.
	1 to: layering layers size do: [ :each | layering layerAt: each put: ((layering layers at: each) asArray shuffleBy: random) ].
	1 to: layering layers size - 1 do: [ :each |
	self assert: (layering crossingCountBelow: each) equals: (self pairwiseCrossingCountBelow: each of: layering) ].
	self assert: layering crossingCount > 1000
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testCrossingsAreRemovedWhenPossible [

	| result |
	result := self crossedGraph computeLayout.
	self assert: (result boundsOfModel: #b2) left < (result boundsOfModel: #b1) left
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testCycleIsBrokenAndItsReversedEdgeStillGoesFromSourceToTarget [

	| graph result back |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #a ) ).
	back := graph edges last.
	result := graph computeLayout.
	self assert: (#( #a #b #c ) collect: [ :each | (result boundsOfModel: each) top ]) equals: #( 0 40 80 ).
	self assert: (result routeOf: back) startPoint y > (result routeOf: back) endPoint y
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testDepthFirstCycleRemoverReversesTheEdgeClosingACycle [

	| graph level mapping |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #a ) ).
	level := LmLevel childrenOf: graph.
	mapping := LmDepthFirstCycleRemover new acyclicConnectionsOf: level.
	self assert: (mapping at: (graph nodeFor: #b) -> (graph nodeFor: #a)) equals: (graph nodeFor: #a) -> (graph nodeFor: #b)
]

{ #category : 'tests - cycle removal' }
LmSugiyamaLayoutTest >> testDepthFirstCycleRemoverReversesTwoEdgesToBreakTwoCycles [
	"The case LmGreedyCycleRemover does better on."

	| graph mapping |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #a ) #( #b #d ) #( #d #a ) ).
	mapping := LmDepthFirstCycleRemover new acyclicConnectionsOf: (LmLevel childrenOf: graph).
	self assert: (self reversedIn: mapping) size equals: 2
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testEdgesPointDownward [

	| graph result |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #a #c ) ).
	result := graph computeLayout.
	self assert: (#( #a #b #c ) collect: [ :each | (result boundsOfModel: each) top ]) equals: #( 0 40 80 )
]

{ #category : 'tests - cycle removal' }
LmSugiyamaLayoutTest >> testGreedyCycleRemoverAnswersAcyclicConnections [

	| graph mapping |
	graph := LmSugiyamaLayout sampleLarge.
	mapping := LmGreedyCycleRemover new acyclicConnectionsOf: (LmLevel childrenOf: graph).
	self assert: (self isAcyclic: mapping values)
]

{ #category : 'tests - cycle removal' }
LmSugiyamaLayoutTest >> testGreedyCycleRemoverBreaksTiesInLevelOrder [

	| graph mapping |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #a ) ).
	mapping := LmGreedyCycleRemover new acyclicConnectionsOf: (LmLevel childrenOf: graph).
	self assert: (self reversedIn: mapping) equals: { (#b -> #a) }
]

{ #category : 'tests - cycle removal' }
LmSugiyamaLayoutTest >> testGreedyCycleRemoverKeepsAnAcyclicGraph [

	| graph mapping |
	graph := self graphWithEdges: #( #( #d #a ) #( #a #b ) #( #a #c ) #( #b #c ) #( #c #e ) ).
	mapping := LmGreedyCycleRemover new acyclicConnectionsOf: (LmLevel childrenOf: graph).
	self assert: (self reversedIn: mapping) isEmpty
]

{ #category : 'tests - cycle removal' }
LmSugiyamaLayoutTest >> testGreedyCycleRemoverReversesOneEdgeBreakingTwoCycles [

	| graph mapping |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #a ) #( #b #d ) #( #d #a ) ).
	mapping := LmGreedyCycleRemover new acyclicConnectionsOf: (LmLevel childrenOf: graph).
	self assert: (self reversedIn: mapping) equals: { (#a -> #b) }
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLayeringCountsCrossings [

	| graph level layering |
	graph := self crossedGraph.
	level := LmLevel childrenOf: graph.
	layering := LmLayering
		            level: level
		            layers: (LmLongestPathLayerer new layersOf: level connections: level connections)
		            connections: level connections.
	self assert: layering crossingCount equals: 1
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLeftRightLongEdgeBendsFollowTheColumns [

	| graph result edge points |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #a #c ) ).
	graph layout orientation: #leftRight.
	result := graph computeLayout.
	edge := graph edges detect: [ :each | each connects: (graph nodeFor: #a) to: (graph nodeFor: #c) ].
	points := result absolutePointsOf: edge.
	self assert: points size equals: 3.
	self assert: (points second x - (result boundsOfModel: #b) floatCenter x) abs < 0.001
]

{ #category : 'tests - maximum layer width' }
LmSugiyamaLayoutTest >> testLeftRightMaximumLayerWidthNarrowsTheHeight [

	| bounded free |
	bounded := self binaryTreeOf: 20 @ 30.
	bounded layout: (LmSugiyamaLayout new
		 orientation: #leftRight;
		 maximumLayerWidth: 300;
		 yourself).
	free := self binaryTreeOf: 20 @ 30.
	free layout: (LmSugiyamaLayout new
		 orientation: #leftRight;
		 yourself).
	self assert: bounded computeLayout extent y < free computeLayout extent y
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLeftRightOrientationPutsLayersInColumns [

	| graph result a b |
	graph := self graphWithEdges: #( #( #a #b ) ).
	graph layout orientation: #leftRight.
	result := graph computeLayout.
	a := (result boundsOfModel: #a) floatCenter.
	b := (result boundsOfModel: #b) floatCenter.
	self assert: b x - a x equals: 30 + 20.
	self assert: b y equals: a y
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLongEdgeBendsOncePerCrossedLayer [

	| graph result edge |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #d ) #( #a #d ) ).
	edge := graph edges last.
	result := graph computeLayout.
	self assert: (result routeOf: edge) points size equals: 4.
	self assert: (((result routeOf: edge) points collect: [ :each | each y ]) copyFrom: 2 to: 3) equals: #( 45 85 )
]

{ #category : 'tests - layering' }
LmSugiyamaLayoutTest >> testLongestPathLayererKeepsMinimumLengths [

	| layers |
	layers := self layersOf: self chainWithAMinimumLength with: LmLongestPathLayerer new.
	self assert: (#( #a #b #c ) collect: [ :each | layers at: each ]) equals: #( 1 4 5 )
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLongestPathPutsANodeBelowItsDeepestPredecessor [

	| graph level layers |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #a #c ) ).
	level := LmLevel childrenOf: graph.
	layers := LmLongestPathLayerer new layersOf: level connections: level connections.
	self assert: (#( #a #b #c ) collect: [ :each | layers at: (graph nodeFor: each) ]) equals: #( 1 2 3 )
]

{ #category : 'tests - maximum layer width' }
LmSugiyamaLayoutTest >> testMaximumLayerWidthIsUnusedByDefault [

	self assert: LmSugiyamaLayout new maximumLayerWidth equals: 0
]

{ #category : 'tests - maximum layer width' }
LmSugiyamaLayoutTest >> testMaximumLayerWidthNarrowsAWideGraph [
	"The layers keep within the width, but the coordinates spread them again: the drawing is narrower than without a limit, not as narrow as the limit (see the plan of the layout advisor)."

	self assert: (self widthOf: (self binaryTreeOf: 30 @ 20) with: (LmSugiyamaLayout new
		  maximumLayerWidth: 300;
		  yourself)) < (self widthOf: (self binaryTreeOf: 30 @ 20) with: LmSugiyamaLayout new)
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testNoSweepKeepsTheOrderOfTheGraph [

	| graph result |
	graph := self graphWithEdges: #( #( #a1 #b1 ) #( #a2 #b2 ) #( #a1 #b2 ) #( #a2 #b1 ) ).
	graph layout sweeps: 0.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b1) left < (result boundsOfModel: #b2) left
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testNodesOfALayerKeepTheGap [

	| graph result |
	graph := self graphWithEdges: #( #( #r #a ) #( #r #b ) #( #r #c ) ).
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) left - (result boundsOfModel: #a) right >= 10.
	self assert: (result boundsOfModel: #c) left - (result boundsOfModel: #b) right >= 10
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testRightLeftOrientationPutsTargetsOnTheLeft [

	| graph result |
	graph := self graphWithEdges: #( #( #a #b ) ).
	graph layout orientation: #rightLeft.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) right < (result boundsOfModel: #a) left
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testShortEdgesLayererKeepsEdgesPointingDown [

	| graph level layers |
	graph := self graphWithEdges: #( #( #a #b ) #( #a #c ) #( #b #d ) #( #c #d ) #( #x #d ) #( #y #x ) #( #d #e ) #( #z #e ) ).
	level := LmLevel childrenOf: graph.
	layers := LmShortEdgesLayerer new layersOf: level connections: level connections.
	self assert: (level connections allSatisfy: [ :each | (layers at: each key) < (layers at: each value) ])
]

{ #category : 'tests - layering' }
LmSugiyamaLayoutTest >> testShortEdgesLayererKeepsMinimumLengths [

	| layers |
	layers := self layersOf: self chainWithAMinimumLength with: LmShortEdgesLayerer new.
	self assert: (#( #a #b #c ) collect: [ :each | layers at: each ]) equals: #( 1 4 5 )
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testShortEdgesLayererNeverLengthensEdges [

	| graph level longest short |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #d ) #( #x #d ) #( #y #d ) #( #y #c ) #( #d #e ) #( #z #e ) ).
	level := LmLevel childrenOf: graph.
	longest := self totalLengthOf: (LmLongestPathLayerer new layersOf: level connections: level connections) in: level.
	short := self totalLengthOf: (LmShortEdgesLayerer new layersOf: level connections: level connections) in: level.
	self assert: short < longest
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testShortEdgesLayererSinksASourceNextToItsSuccessor [

	| graph level layers |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #d ) #( #x #d ) ).
	level := LmLevel childrenOf: graph.
	layers := LmShortEdgesLayerer new layersOf: level connections: level connections.
	self assert: (#( #a #b #c #d #x ) collect: [ :each | layers at: (graph nodeFor: each) ]) equals: #( 1 2 3 4 3 )
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testShortEdgesLayererStartsAtLayerOne [

	| graph level layers |
	graph := self graphWithEdges: #( #( #a #b ) #( #x #b ) ).
	level := LmLevel childrenOf: graph.
	layers := LmShortEdgesLayerer new layersOf: level connections: level connections.
	self assert: (layers values inject: layers values first into: [ :min :each | min min: each ]) equals: 1
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> totalLengthOf: aDictionary in: aLevel [
	"Answer the number of layers crossed by all the connections of aLevel, given the layers of aDictionary."

	^ aLevel connections inject: 0 into: [ :sum :each | sum + ((aDictionary at: each value) - (aDictionary at: each key)) abs ]
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> widthOf: aGraph with: aLayout [

	aGraph layout: aLayout.
	^ aGraph computeLayout extent x
]
