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
LmSugiyamaLayoutTest >> crossedGraph [
	"In insertion order, a1-b2 and a2-b1 cross."

	| graph |
	graph := self graphWithEdges: #(  ).
	#( #a1 #a2 #b1 #b2 ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	graph addEdgeFromModel: #a1 toModel: #b2.
	graph addEdgeFromModel: #a2 toModel: #b1.
	^ graph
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

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testBottomUpOrientationPutsTargetsAbove [

	| graph result |
	graph := self graphWithEdges: #( #( #a #b ) ).
	graph layout orientation: #bottomUp.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) bottom < (result boundsOfModel: #a) top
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

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testEdgesPointDownward [

	| graph result |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #a #c ) ).
	result := graph computeLayout.
	self assert: (#( #a #b #c ) collect: [ :each | (result boundsOfModel: each) top ]) equals: #( 0 40 80 )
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

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLongestPathPutsANodeBelowItsDeepestPredecessor [

	| graph level layers |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #a #c ) ).
	level := LmLevel childrenOf: graph.
	layers := LmLongestPathLayerer new layersOf: level connections: level connections.
	self assert: (#( #a #b #c ) collect: [ :each | layers at: (graph nodeFor: each) ]) equals: #( 1 2 3 )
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
