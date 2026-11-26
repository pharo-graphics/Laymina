"
I check `LmRadialTreeLayout` on its placement, whose origin is the center of the rings: the root at the center, ring distances, leaf angles adapted to the room nodes need, parents at the mean angle of their children, aligned leaves, several roots, inner rings moving out next to crowded ones, and no overlap on a class hierarchy.
"
Class {
	#name : 'LmRadialTreeLayoutTest',
	#superclass : 'TestCase',
	#instVars : [
		'graph',
		'placement'
	],
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmRadialTreeLayoutTest >> centerOf: aModel [

	^ placement centerOf: (graph nodeFor: aModel)
]

{ #category : 'private' }
LmRadialTreeLayoutTest >> distanceOf: aModel [

	^ (self centerOf: aModel) r
]

{ #category : 'private' }
LmRadialTreeLayoutTest >> place: anArray with: aLayout [
	"Lay out with aLayout a level of 10 @ 10 nodes joined by the pairs of models of anArray, keeping the placement: the center of the rings is the origin."

	graph := LmGraph new.
	anArray do: [ :pair | pair do: [ :each | (graph includesModel: each) ifFalse: [ graph addNode: each extent: 10 @ 10 ] ] ].
	anArray do: [ :pair | pair first = pair last ifFalse: [ graph addEdgeFromModel: pair first toModel: pair last ] ].
	placement := aLayout place: (LmLevel childrenOf: graph)
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testAlignedLeavesShareTheOuterRing [

	| layout |
	layout := LmRadialTreeLayout new
		          alignLeaves: true;
		          yourself.
	self place: #( #( #r #a ) #( #r #b ) #( #a #c ) #( #a #d ) ) with: layout.
	self assert: ((self distanceOf: #b) - (self distanceOf: #c)) abs < 0.001.
	self assert: (self distanceOf: #b) > (self distanceOf: #a)
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testChildrenAreOnARingOneLevelGapAway [
	"The root at the center reaches half its diagonal in every direction; a child reaches half its extent along its own radius, 5 for these 10 @ 10 squares on the axes."

	self place: #( #( #r #a ) #( #r #b ) #( #r #c ) #( #r #d ) ) with: LmRadialTreeLayout new.
	self assert:
		((#( #a #b #c #d ) collect: [ :each | self distanceOf: each ]) allSatisfy: [ :each |
			 (each - (200 sqrt / 2 + 40 + 5)) abs < 0.001 ])
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testChildrenSortBlockOrdersTheLeavesFromTheStartAngle [

	self place: #( #( #r #b ) #( #r #a ) ) with: (LmRadialTreeLayout new
		 childrenSortBlock: [ :x :y | x <= y ];
		 yourself).
	self assert: (self centerOf: #a) y < (self centerOf: #b) y
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testDeepestParentsPutANodeOnTheRingAfterItsDeepestParent [

	self place: #( #( #r #c ) #( #r #a ) #( #a #c ) ) with: (LmRadialTreeLayout new
		 parents: #deepest;
		 yourself).
	self assert: (self distanceOf: #c) > (self distanceOf: #a)
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testLeavesShareTheCircleInEqualAnglesFromTheTop [

	self place: #( #( #r #a ) #( #r #b ) #( #r #c ) #( #r #d ) ) with: LmRadialTreeLayout new.
	self assert: (self centerOf: #a) x abs < 0.001.
	self assert: (self centerOf: #a) y < 0.
	self assert: (self centerOf: #b) x > 0.
	self assert: (self centerOf: #b) y abs < 0.001
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testNeighborsOnACrowdedRingDoNotOverlap [

	| bounds |
	self
		place: ((1 to: 40) collect: [ :each |
			 {
				 #r.
				 each } ])
		with: LmRadialTreeLayout new.
	bounds := (1 to: 40) collect: [ :each | placement boundsOf: (graph nodeFor: each) ].
	self assert: ((1 to: 40) noneSatisfy: [ :index | (bounds at: index) intersects: (bounds atWrap: index + 1) ])
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testNoTwoNodesOverlapInAClassHierarchy [

	| bounds |
	graph := LmGraph new.
	graph
		nodes: (Collection withAllSubclasses asSortedCollection: [ :a :b | a name <= b name ])
		extent: [ :each | each name size * 6 @ 14 ].
	graph edgesFrom: #superclass.
	placement := LmRadialTreeLayout new place: (LmLevel childrenOf: graph).
	bounds := graph nodes collect: [ :each | placement boundsOf: each ].
	self assert:
		((1 to: bounds size) allSatisfy: [ :i | (i + 1 to: bounds size) noneSatisfy: [ :j | (bounds at: i) intersects: (bounds at: j) ] ])
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testParentTakesTheMeanAngleOfItsFirstAndLastChild [

	| angles |
	self place: #( #( #r #e ) #( #r #a ) #( #a #c ) #( #a #d ) ) with: LmRadialTreeLayout new.
	angles := #( #a #c #d ) collect: [ :each | (self centerOf: each) theta ].
	self assert: (angles first - (angles second + angles third / 2)) abs < 0.001
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testRingInsideACrowdedRingMovesOutward [
	"Forty leaves crowd the outer ring far out; their single parent moves out next to them instead of staying one level gap from the root."

	| pairs |
	pairs := OrderedCollection with: #( #r #p ).
	1 to: 40 do: [ :each |
		pairs add: {
			#p.
			each } ].
	self place: pairs with: LmRadialTreeLayout new.
	self assert: (self distanceOf: 1) - (self distanceOf: #p) <= (200 sqrt / 2 + 40 + 7.5 + 0.001)
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testSeveralRootsShareTheFirstRing [

	self place: #( #( #a #b ) #( #c #d ) ) with: LmRadialTreeLayout new.
	self assert: ((self distanceOf: #a) - (self distanceOf: #c)) abs < 0.001.
	self assert: (self distanceOf: #a) > 0.
	self assert: (self distanceOf: #b) > (self distanceOf: #a)
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testSingleRootIsAtTheCenter [

	self place: #( #( #r #a ) #( #r #b ) #( #r #c ) ) with: LmRadialTreeLayout new.
	self assert: (self distanceOf: #r) < 0.001
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testWideLeavesGetMoreAngleWhereTheyLieSideBySide [
	"Wide leaves lie side by side at the top and bottom of the ring but stacked on its sides; giving each leaf the angle it needs where it lies keeps the ring well under the radius equal angles need (about 0.6 of it here)."

	| equalAngleRadius |
	graph := LmGraph new.
	graph addNode: #r extent: 10 @ 10.
	1 to: 24 do: [ :each |
		graph addNode: each extent: 100 @ 10.
		graph addEdgeFromModel: #r toModel: each ].
	placement := LmRadialTreeLayout new place: (LmLevel childrenOf: graph).
	equalAngleRadius := 110 / (2 * (Float pi / 24) sin).
	self assert: (self distanceOf: 1) < (equalAngleRadius * 0.7)
]

{ #category : 'tests' }
LmRadialTreeLayoutTest >> testWideNodesAtTheTopOfARingNeedOnlyTheirHeightAlongTheRadius [

	| wide |
	graph := LmGraph new.
	graph addNode: #r extent: 10 @ 10.
	graph addNode: #a extent: 200 @ 10.
	graph addEdgeFromModel: #r toModel: #a.
	placement := LmRadialTreeLayout new place: (LmLevel childrenOf: graph).
	wide := self distanceOf: #a.
	self assert: (wide - (200 sqrt / 2 + 40 + 5)) abs < 0.001
]
