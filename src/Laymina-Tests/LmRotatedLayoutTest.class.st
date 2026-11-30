"
I check that `LmRotatedLayout` turns the placement of its layout: positions for right angles, the turned extents its layout sees, waypoints, and no overlap for other angles.
"
Class {
	#name : 'LmRotatedLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmRotatedLayoutTest >> line [

	^ LmHorizontalLineLayout new
		  gap: 0;
		  yourself
]

{ #category : 'private' }
LmRotatedLayoutTest >> originsOf: aCollection laidOutWith: aLayout extent: aPoint [
	"Lay out with aLayout a node of extent aPoint for each element of aCollection; answer the origin of every node, in order."

	| graph result |
	graph := LmGraph new.
	graph layout: aLayout.
	graph nodes: aCollection extent: [ :each | aPoint ].
	result := graph computeLayout.
	^ aCollection collect: [ :each | (result boundsOfModel: each) origin ] as: Array
]

{ #category : 'private' }
LmRotatedLayoutTest >> rowOfTwo [
	"Answer a flow of rows two nodes long, without gaps."

	^ LmFlowLayout new
		  nodesPerLine: 2;
		  gap: 0;
		  yourself
]

{ #category : 'tests' }
LmRotatedLayoutTest >> testDefaultTurnsAFlowByNothing [

	| layout |
	layout := LmRotatedLayout new.
	self assert: layout layout class equals: LmFlowLayout.
	self assert: layout angle isZero
]

{ #category : 'tests' }
LmRotatedLayoutTest >> testDiagonalNodesDoNotOverlap [

	| random graph result bounds |
	random := Random seed: 7.
	graph := LmGraph new.
	graph layout: (LmRotatedLayout new
		 layout: LmFlowLayout new;
		 angle: 30;
		 yourself).
	graph nodes: (1 to: 30) extent: [ :each | (random nextInteger: 50) + 5 @ ((random nextInteger: 30) + 5) ].
	result := graph computeLayout.
	bounds := (1 to: 30) collect: [ :each | result boundsOfModel: each ].
	bounds doWithIndex: [ :each :index | (bounds allButFirst: index) do: [ :other | self deny: (each intersects: other) ] ]
]

{ #category : 'tests' }
LmRotatedLayoutTest >> testHalfTurnFillsFromRightToLeft [

	self
		assert: (self
			 originsOf: (1 to: 3)
			 laidOutWith: (LmRotatedLayout new
				  layout: self line;
				  angle: 180;
				  yourself)
			 extent: 10 @ 10)
		equals: {
			(20 @ 0).
			(10 @ 0).
			(0 @ 0) }
]

{ #category : 'tests' }
LmRotatedLayoutTest >> testQuarterTurnFillsFromBottomToTop [

	self
		assert: (self
			 originsOf: (1 to: 3)
			 laidOutWith: (LmRotatedLayout new
				  layout: self line;
				  angle: 90;
				  yourself)
			 extent: 10 @ 10)
		equals: {
			(0 @ 20).
			(0 @ 10).
			(0 @ 0) }
]

{ #category : 'tests' }
LmRotatedLayoutTest >> testQuarterTurnOfAFlowFillsColumnsUpwardStackedRightward [

	self
		assert: (self
			 originsOf: (1 to: 4)
			 laidOutWith: (LmRotatedLayout new
				  layout: self rowOfTwo;
				  angle: 90;
				  yourself)
			 extent: 10 @ 10)
		equals: {
			(0 @ 10).
			(0 @ 0).
			(10 @ 10).
			(10 @ 0) }
]

{ #category : 'tests' }
LmRotatedLayoutTest >> testTurnedLayoutSeesTurnedNodes [
	"Nodes three times as wide as high, turned a quarter, are placed by the line as nodes three times as high as wide: they end up stacked one height apart."

	self
		assert: (self
			 originsOf: (1 to: 3)
			 laidOutWith: (LmRotatedLayout new
				  layout: self line;
				  angle: 90;
				  yourself)
			 extent: 30 @ 10)
		equals: {
			(0 @ 20).
			(0 @ 10).
			(0 @ 0) }
]

{ #category : 'tests' }
LmRotatedLayoutTest >> testWaypointsAreTurned [
	"A quarter turn of a layered layout gives the same waypoints, turned, as the layered layout of the turned nodes."

	| upright |
	upright := self waypointFromFirstNodeIn: LmSugiyamaLayout new extent: 10 @ 20.
	self
		assert: (self
			 waypointFromFirstNodeIn: (LmRotatedLayout new
				  layout: LmSugiyamaLayout new;
				  angle: 90;
				  yourself)
			 extent: 20 @ 10)
		equals: upright y @ upright x negated
]

{ #category : 'tests' }
LmRotatedLayoutTest >> testZeroAngleKeepsThePlacementOfTheLayout [

	self
		assert: (self
			 originsOf: (1 to: 3)
			 laidOutWith: (LmRotatedLayout new
				  layout: self rowOfTwo;
				  angle: 0;
				  yourself)
			 extent: 10 @ 10)
		equals: {
			(0 @ 0).
			(10 @ 0).
			(0 @ 10) }
]

{ #category : 'private' }
LmRotatedLayoutTest >> waypointFromFirstNodeIn: aLayout extent: aPoint [
	"Lay out with aLayout three nodes of extent aPoint, a to b to c, and a to c, whose edge skips a layer; answer its waypoint relative to the center of a."

	| graph edge result bounds |
	graph := LmGraph new.
	graph layout: aLayout.
	graph nodes: #( #a #b #c ) extent: [ :each | aPoint ].
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #b toModel: #c.
	edge := graph addEdgeFromModel: #a toModel: #c.
	result := graph computeLayout.
	bounds := result absoluteBoundsOfModel: #a.
	^ (result absoluteWaypointsOf: edge) first - (bounds origin + (bounds extent / 2))
]
