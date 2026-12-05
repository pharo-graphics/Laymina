"
I check that an `LmLayoutAdvisor` ranks the bids of the selectors with its ranking, that bids give their fit, cost and reasons, and that its best bid is the choice of `LmAutomaticLayout` on the graphs of `LmAutomaticLayoutTest` and on the sample graphs of the layouts.
"
Class {
	#name : 'LmLayoutAdvisorTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Advisor-Tests',
	#package : 'Laymina-Advisor-Tests'
}

{ #category : 'private' }
LmLayoutAdvisorTest >> assertBestFor: aLevel is: aSymbol [
	"The best bid is aSymbol, as the choice of the automatic layout."

	self assert: (LmLayoutAdvisor new bestBidFor: aLevel) name equals: aSymbol.
	self assert: (LmAutomaticLayout new choiceFor: aLevel) equals: aSymbol
]

{ #category : 'private' }
LmLayoutAdvisorTest >> bidOf: aSelector for: aLevel [
	"Answer the only bid of aSelector for aLevel."

	| basket |
	basket := LmLayoutBasket on: (LmGraphProfile on: aLevel) ranking: LmBidRanking byFit.
	aSelector bidOn: basket.
	self assert: basket bids size equals: 1.
	^ basket best
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> hubsEdges: aHubCount size: aCount [
	"Edges of aCount nodes: the first aHubCount nodes are hubs joined in a ring, every other node hangs under one hub."

	^ ((1 to: aHubCount) collect: [ :each |
		   {
			   each.
			   (each \\ aHubCount + 1) } ]) , ((aHubCount + 1 to: aCount) collect: [ :each |
			   {
				   (each \\ aHubCount + 1).
				   each } ])
]

{ #category : 'private' }
LmLayoutAdvisorTest >> levelOf: aCount edges: aCollection [
	"Answer the level of the numbers 1 to aCount, 10 @ 10 each, with an edge for each pair of aCollection."

	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: aCount) extent: [ :each | 10 @ 10 ].
	aCollection do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ LmLevel childrenOf: graph
]

{ #category : 'private' }
LmLayoutAdvisorTest >> ring [

	^ self levelOf: 8 edges: ((1 to: 8) collect: [ :each |
		   {
			   each.
			   (each \\ 8 + 1) } ])
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testASelectorBidsNothingWhenTheLayoutDoesNotFit [

	| basket |
	basket := LmLayoutBasket on: (LmGraphProfile on: (self levelOf: 10 edges: #(  ))) ranking: LmBidRanking byFit.
	LmCircleLayoutSelector new bidOn: basket.
	self assert: basket isEmpty
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testBestBidHoldsALayoutOfItsKind [

	self assert: (LmLayoutAdvisor new bestBidFor: self ring) layout class equals: LmCircleLayout
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testBidsAreRankedByFit [

	| fits |
	fits := (LmLayoutAdvisor new bidsFor: self ring) collect: [ :each | each fit ].
	self assert: fits size > 1.
	self assert: fits asArray equals: (fits sorted: [ :a :b | a >= b ]) asArray
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testBidsGiveTheirFitCostAndReasons [

	(LmLayoutAdvisor new bidsFor: self ring) do: [ :each |
		self assert: (each fit between: 0 and: 1).
		self assert: each cost > 0.
		self deny: each reasons isEmpty ]
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testBushyTreeGoesInBalloons [

	| edges |
	edges := #( #( 1 2 ) #( 1 3 ) ) , ((4 to: 12) collect: [ :each |
		          {
			          2.
			          each } ]) , ((13 to: 21) collect: [ :each |
			          {
				          3.
				          each } ]).
	self assertBestFor: (self levelOf: 21 edges: edges) is: #balloonTree
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testConcentricBidsNothingWithoutHubs [

	| basket |
	basket := LmLayoutBasket
		          on: (LmGraphProfile on: (self levelOf: 12 edges: ((1 to: 11) collect: [ :each |
			             {
				             each.
				             (each + 1) } ])))
		          ranking: LmBidRanking byFit.
	LmConcentricLayoutSelector new bidOn: basket.
	self assert: basket bids isEmpty
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testCyclicGraphGetsStress [

	| edges |
	edges := OrderedCollection new.
	1 to: 10 do: [ :each |
		#( 1 3 ) do: [ :step |
			| other |
			other := each + step - 1 \\ 10 + 1.
			edges
				add: {
					each.
					other };
				add: {
					other.
					each } ] ].
	self assertBestFor: (self levelOf: 10 edges: edges) is: #stress
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testDeepTreeGoesInATree [

	self
		assertBestFor: (self levelOf: 10 edges: ((1 to: 9) collect: [ :each |
			  {
				  each.
				  (each + 1) } ]))
		is: #tree
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testFewHubsGoOnConcentricRings [

	self assertBestFor: (self levelOf: 30 edges: (self hubsEdges: 3 size: 30)) is: #concentric
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testHubGoesInTheMiddleOfACircle [

	self
		assertBestFor: (self levelOf: 12 edges: ((2 to: 12) collect: [ :each |
			  {
				  1.
				  each } ]) , ((2 to: 11) collect: [ :each |
					  {
						  each.
						  (each + 1) } ]))
		is: #centeredCircle
]

{ #category : 'tests - bids' }
LmLayoutAdvisorTest >> testLayeredBidsConcentratedWhenLongEdgesShareAnEnd [

	| basket level bids |
	level := self levelOf: 7 edges: #( #( 1 2 ) #( 2 3 ) #( 3 4 ) #( 1 5 ) #( 1 6 ) #( 1 7 ) #( 4 5 ) #( 4 6 ) #( 4 7 ) ).
	basket := LmLayoutBasket on: (LmGraphProfile on: level) ranking: LmBidRanking byFit.
	LmLayeredLayoutSelector new bidOn: basket.
	bids := basket bids.
	self assert: bids size equals: 2.
	self deny: basket best layout concentrates.
	self assert: (bids detect: [ :each | each layout concentrates ]) fit < basket best fit
]

{ #category : 'tests - bids' }
LmLayoutAdvisorTest >> testLayeredBidsOnceWhenFewLongEdgesShareAnEnd [

	| basket |
	basket := LmLayoutBasket
		          on:
		          (LmGraphProfile on:
			           (self levelOf: 6 edges: #( #( 1 2 ) #( 1 3 ) #( 2 4 ) #( 3 4 ) #( 4 5 ) #( 2 5 ) #( 5 6 ) #( 3 6 ) )))
		          ranking: LmBidRanking byFit.
	LmLayeredLayoutSelector new bidOn: basket.
	self assert: basket bids size equals: 1
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testMostlyAcyclicGraphGoesInLayers [

	self
		assertBestFor: (self levelOf: 6 edges: #( #( 1 2 ) #( 1 3 ) #( 2 4 ) #( 3 4 ) #( 4 5 ) #( 2 5 ) #( 5 6 ) #( 3 6 ) ))
		is: #layered
]

{ #category : 'tests - width' }
LmLayoutAdvisorTest >> testNoWidthBidWithoutATargetWidth [

	| basket |
	basket := LmLayoutBasket
		          on: (LmGraphProfile on: (LmLevel childrenOf: LmSugiyamaLayout samplePackages graph))
		          ranking: LmBidRanking byFit.
	LmLayeredLayoutSelector new bidOn: basket.
	self assert: (basket bids noneSatisfy: [ :each | each layout maximumLayerWidth > 0 ])
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testNodesWithoutEdgesGoInAGrid [

	self assertBestFor: (self levelOf: 10 edges: #(  )) is: #grid
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testRingGoesOnACircle [

	self assertBestFor: self ring is: #circle
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testSampleGraphsKeepTheirChoices [
	"The choices of the first-match rules of LmAutomaticLayout on the sample graphs, recorded before it asked the advisor."

	{
		(LmTreeLayout smallTreeSample -> #tree).
		(LmTreeLayout largeTreeSample -> #tree).
		(LmSugiyamaLayout sampleNotATree -> #layered).
		(LmSugiyamaLayout samplePackages -> #layered).
		(LmTreeMapLayout sampleWeightedBoxes -> #grid).
		(LmComponentsLayout sampleForest -> #tree) } do: [ :each |
		self assertBestFor: (LmLevel childrenOf: each key graph) is: each value ].
	self assertBestFor: LmLevel instanceCollectionHierarchy is: #tree
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testStressCostsMoreThanACircle [

	self assert:
		(self bidOf: LmStressLayoutSelector new for: self ring) cost > (self bidOf: LmCircleLayoutSelector new for: self ring) cost
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testTheAdvisorRanksWithItsRanking [
	"With speed weighed as much as fit, a ring of 300 nodes still goes on a circle, cheap and fitting, but stress, quadratic, drops below the grid."

	| advisor ring names |
	ring := self levelOf: 300 edges: ((1 to: 300) collect: [ :each |
		         {
			         each.
			         (each \\ 300 + 1) } ]).
	names := (LmLayoutAdvisor new bidsFor: ring) collect: [ :each | each name ] as: Array.
	self assert: (names indexOf: #stress) < (names indexOf: #grid).
	advisor := LmLayoutAdvisor new
		           ranking: LmBidRanking byFitAndSpeed;
		           yourself.
	names := (advisor bidsFor: ring) collect: [ :each | each name ] as: Array.
	self assert: names first equals: #circle.
	self assert: (names indexOf: #grid) < (names indexOf: #stress)
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testThousandNodesGetForce [

	self
		assertBestFor: (self levelOf: 1000 edges: ((1 to: 999) collect: [ :each |
			  {
				  each.
				  (each \\ 7 + 1) } ]))
		is: #force
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testTreeWithHubsDoesNotGoOnConcentricRings [

	| edges |
	edges := (self hubsEdges: 3 size: 30) allButFirst: 3.
	edges := edges , #( #( 1 2 ) #( 1 3 ) ).
	self deny: (LmLayoutAdvisor new bestBidFor: (self levelOf: 30 edges: edges)) name equals: #concentric
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testTwoNodesGoInAGrid [

	self assertBestFor: (self levelOf: 2 edges: #( #( 1 2 ) )) is: #grid
]

{ #category : 'tests - width' }
LmLayoutAdvisorTest >> testWidthBelowEveryNodeIsOutOfReach [

	self assert: (self widthBidFor: 100) fit equals: 0.1
]

{ #category : 'tests - width' }
LmLayoutAdvisorTest >> testWidthReachedOnlyWithConcentratedEdges [

	| bid |
	bid := self widthBidFor: 400.
	self assert: bid layout concentrates.
	self assert: bid layout maximumLayerWidth equals: 400.
	self assert: bid fit equals: 0.72
]

{ #category : 'tests - width' }
LmLayoutAdvisorTest >> testWidthReachedPlainly [

	| bid |
	bid := self widthBidFor: 1000.
	self deny: bid layout concentrates.
	self assert: bid fit equals: 0.75
]

{ #category : 'private' }
LmLayoutAdvisorTest >> widthBidFor: aWidth [
	"Answer the layered bid keeping within aWidth for the package dependencies."

	| basket |
	basket := LmLayoutBasket
		          on: (LmGraphProfile on: (LmLevel childrenOf: LmSugiyamaLayout samplePackages graph))
		          ranking: LmBidRanking byFit.
	basket targetWidth: aWidth.
	LmLayeredLayoutSelector new bidOn: basket.
	^ basket bids detect: [ :each | each layout maximumLayerWidth > 0 ]
]
